--!strict
-- Runs every NPC interaction: approach, confirmation, conversation and cleanup.
-- The rules live in InteractionLogic and DialogueState. There is one session at a time.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Interaction)
local DialogueState = require(ReplicatedStorage.Shared.Dialogue.DialogueState)
local Types = require(ReplicatedStorage.Shared.Dialogue.Types)
local ClickToMove = require(script.Parent.Parent.Movement.ClickToMove)
local DialogueView = require(script.Parent.Parent.UI.DialogueView)
local HoverHighlight = require(script.Parent.HoverHighlight)
local InteractionLogic = require(script.Parent.InteractionLogic)
local NpcPicker = require(script.Parent.NpcPicker)
local TapInput = require(script.Parent.TapInput)

local NpcInteraction = {}

type Session = {
	model: Model,
	npc: Types.NpcDefinition,
	character: Model,
	root: BasePart,
	mode: InteractionLogic.Mode,
	state: Types.State,
	points: { Vector3 }, -- places to stand that have not been tried yet
}

local startedEvent = Instance.new("BindableEvent")
local endedEvent = Instance.new("BindableEvent")

-- Both fire with (npcId: string, model: Model). Started fires on Yes, not when the question opens.
-- Every started is followed by exactly one ended, whatever closes the conversation.
NpcInteraction.started = startedEvent.Event
NpcInteraction.ended = endedEvent.Event

local player = Players.LocalPlayer
local session: Session? = nil
local enabled = true -- off in combat
-- Roblox's own player scripts, which run the thumbstick. They have no types.
local playerModule: any = (require)("@rbx/PlayerModule")
local moveAction: InputAction? = nil

-- Right-click movement is PlayModeController's; this is the thumbstick
local function setControlsEnabled(on: boolean)
	playerModule.ControlModule.Enabled = on
end

local function setMode(current: Session, mode: InteractionLogic.Mode)
	local change = InteractionLogic.conversationChange(current.mode, mode)
	current.mode = mode
	if change == "started" then
		setControlsEnabled(false)
		startedEvent:Fire(current.npc.id, current.model)
	elseif change == "ended" then
		setControlsEnabled(true)
		endedEvent:Fire(current.npc.id, current.model)
	end
end

local function endSession()
	local current = session
	if not current then
		return
	end
	-- Cleared first, so the cancelled walk below does not end it a second time
	session = nil
	DialogueView.hide()
	if current.mode == "approaching" then
		ClickToMove.cancel()
	end
	setMode(current, "closed")
end

local function act(action: Types.Action)
	local current = session
	if not current then
		return
	end
	local nextState = DialogueState.apply(current.state, action, current.npc)
	if nextState == current.state then
		return
	end
	current.state = nextState
	if nextState.phase == "closed" then
		endSession()
		return
	end

	setMode(current, nextState.phase)
	local line = DialogueState.currentLine(nextState, current.npc)
	local content = InteractionLogic.content(
		nextState.phase,
		current.npc.displayName,
		DialogueState.confirmText(current.npc),
		line and line.text
	)
	if content then
		DialogueView.show(content)
	end
end

local function approach(current: Session)
	local point = table.remove(current.points, 1)
	if not point then
		endSession()
		return
	end

	ClickToMove.moveTo(point, function()
		return NpcPicker.isNear(current.root.Position, current.model)
	end, function(result)
		if session ~= current then
			return
		end
		if result == "arrived" then
			act("open")
		elseif result == "failed" then
			approach(current)
		else
			endSession()
		end
	end)
end

-- Returns whether the ray points at an NPC, in which case the click belongs to it
local function interact(ray: Ray): boolean
	local model, npc = NpcPicker.pick(ray)
	if not model or not npc then
		return false
	end
	if session and session.model == model then
		return true -- already on the way, or already asking
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not character or not humanoid or humanoid.Health <= 0 or not root then
		return true
	end

	endSession()
	ClickToMove.cancel()
	local current: Session = {
		model = model,
		npc = npc,
		character = character,
		root = root,
		mode = "approaching",
		state = DialogueState.new(npc),
		points = {},
	}
	session = current
	if NpcPicker.isNear(root.Position, model) then
		act("open")
	else
		current.points = NpcPicker.standPoints(root.Position, model)
		approach(current)
	end
	return true
end

local function inConversation(): boolean
	return session ~= nil and InteractionLogic.locksControls(session.mode)
end

local function pickModel(ray: Ray): Model?
	local model = NpcPicker.pick(ray)
	return model
end

local function onTap(ray: Ray)
	if not enabled or inConversation() then
		return
	end
	interact(ray)
end

-- Checked every frame, so no way of dying or removing an NPC can leave the controls locked
local function update()
	local current = session
	if not current then
		return
	end
	local humanoid = current.character:FindFirstChildOfClass("Humanoid")
	local alive = player.Character == current.character
		and humanoid ~= nil
		and humanoid.Health > 0
		and current.root:IsDescendantOf(workspace)
	local present = current.model:IsDescendantOf(workspace) and CollectionService:HasTag(current.model, Config.tag)
	local moving = InteractionLogic.thumbstickMoving(
		UserInputService.PreferredInput == Enum.PreferredInput.Touch,
		if moveAction then (moveAction:GetState() :: Vector2).Magnitude else 0,
		Config.thumbstickDeadzone
	)

	if InteractionLogic.interrupted(current.mode, alive, present, moving) then
		endSession()
	end
end

-- Turning it off closes whatever is open, and NPCs cannot be hovered or tapped
function NpcInteraction.setEnabled(value: boolean)
	enabled = value
	if not value then
		endSession()
	end
end

function NpcInteraction.start()
	DialogueView.start(act)
	ClickToMove.setClickClaim(interact)
	ClickToMove.groundMoveStarted:Connect(endSession)
	TapInput.start(onTap)
	HoverHighlight.start(pickModel, function()
		return not enabled or inConversation()
	end)
	RunService.Heartbeat:Connect(update)

	-- Roblox adds its player scripts itself, possibly after this script starts
	task.spawn(function()
		local contexts = StarterPlayer:WaitForChild("PlayerModule"):WaitForChild("InputContexts")
		moveAction = contexts:WaitForChild("CharacterContext"):WaitForChild("MoveAction") :: InputAction
	end)
end

return NpcInteraction
