--!strict
-- The camera during a conversation. Follows NpcInteraction's started and ended and knows no dialogue rules.
-- The shots come from ShotFraming and the choice between them from ShotSelector.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local CameraConfig = require(ReplicatedStorage.Shared.Config.Camera)
local Config = require(ReplicatedStorage.Shared.Config.DialogueCamera)
local CameraController = require(script.Parent.Parent.Camera.CameraController)
local LocalVisibility = require(script.Parent.Parent.Camera.LocalVisibility)
local ViewProbe = require(script.Parent.Parent.Camera.ViewProbe)
local NpcInteraction = require(script.Parent.Parent.Interaction.NpcInteraction)
local Facing = require(script.Parent.Facing)
local ShotFraming = require(script.Parent.ShotFraming)
local ShotSelector = require(script.Parent.ShotSelector)

local DialogueCamera = {}

-- Measured from the root part, which animations do not move, so the camera does not sway with an idle
type Subject = { root: BasePart, headHeight: number }

type Conversation = {
	model: Model,
	player: Subject,
	npc: Subject,
	shot: ShotFraming.Shot,
	state: ShotSelector.State,
	sinceCheck: number,
	fadeUntil: { [Instance]: number }, -- blockers that are transparent, and until when
}

type Rating = { cost: number, blockers: { Instance } }

local MODE = "dialogue"

local conversation: Conversation? = nil
-- Set while chat bubbles are off
local bubbles: { config: BubbleChatConfiguration, enabled: boolean }? = nil

local function newSubject(model: Model): Subject?
	local root = model:FindFirstChild("HumanoidRootPart")
		or model.PrimaryPart
		or model:FindFirstChildWhichIsA("BasePart", true)
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local head = model:FindFirstChild("Head", true)
	if head and head:IsA("BasePart") then
		return { root = root, headHeight = head.Position.Y - root.Position.Y }
	end
	local center, size = model:GetBoundingBox()
	return { root = root, headHeight = center.Position.Y + size.Y / 2 - Config.headTop - root.Position.Y }
end

local function headOf(subject: Subject): ShotFraming.Vec
	local position = subject.root.Position
	return { x = position.X, y = position.Y + subject.headHeight, z = position.Z }
end

local function newScene(player: Subject, npc: Subject): ShotFraming.Scene
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local height = math.max(size.Y, 1)
	local look = player.root.CFrame.LookVector
	return {
		player = headOf(player),
		npc = headOf(npc),
		fallbackX = look.X,
		fallbackZ = look.Z,
		aspect = math.max(size.X, 1) / height,
		-- In a tiny window the box covers most of the screen, and no shot could avoid it
		boxShare = math.min(Config.dialogueBoxHeight / height, 0.5),
	}
end

local function toVector3(point: ShotFraming.Vec): Vector3
	return Vector3.new(point.x, point.y, point.z)
end

local function rate(shot: ShotFraming.Shot, scene: ShotFraming.Scene, model: Model): Rating
	local view = ShotFraming.view(shot, scene, Config)
	local position = toVector3(view.position)
	local probe = ViewProbe.new({ model })
	for _, point in ShotFraming.sightPoints(scene, Config) do
		ViewProbe.line(probe, position, toVector3(point))
	end
	-- Room around the camera itself, so it is not half inside a wall
	ViewProbe.sweep(probe, toVector3(scene.player), position, Config.cameraRadius)

	local framed = ShotFraming.isFramed(view, scene, Config)
	return {
		cost = ShotSelector.cost(#probe.blockers, probe.terrain, framed, Config),
		blockers = probe.blockers,
	}
end

local function rateAll(scene: ShotFraming.Scene, model: Model): ({ ShotFraming.Shot }, { Rating }, { number })
	local shots: { ShotFraming.Shot } = {}
	local ratings: { Rating } = {}
	local costs: { number } = {}
	for i, shot in ShotFraming.shots(Config) do
		shots[i] = ShotFraming.fit(shot, scene, Config)
		ratings[i] = rate(shots[i], scene, model)
		costs[i] = ratings[i].cost
		-- Nothing later in the list can beat a clear shot
		if costs[i] == 0 then
			break
		end
	end
	return shots, ratings, costs
end

-- Blockers stay transparent for a moment after they leave the view, so one at the edge does not flicker
local function updateFades(current: Conversation, blockers: { Instance })
	local now = os.clock()
	for _, blocker in blockers do
		current.fadeUntil[blocker] = now + Config.fadeHold
	end
	local faded: { Instance } = {}
	for blocker, untilTime in current.fadeUntil do
		if untilTime > now then
			table.insert(faded, blocker)
		else
			current.fadeUntil[blocker] = nil
		end
	end
	LocalVisibility.set("shot", faded, CameraConfig.fadedTransparency, false)
end

local function checkShot(current: Conversation, elapsed: number)
	local scene = newScene(current.player, current.npc)
	local rating = rate(current.shot, scene, current.model)
	current.state = ShotSelector.step(current.state, elapsed, rating.cost)

	if ShotSelector.maySwitch(current.state, Config) then
		local shots, ratings, costs = rateAll(scene, current.model)
		local better = ShotSelector.better(rating.cost, costs, Config)
		if better then
			current.shot = shots[better]
			rating = ratings[better]
			current.state = ShotSelector.start(rating.cost, Config)
			CameraController.glide()
		else
			current.state = ShotSelector.stay(current.state)
		end
	end
	updateFades(current, if ShotSelector.isBlocked(current.state, Config) then rating.blockers else {})
end

-- Looked up every frame, which covers players who join or respawn during the conversation
local function hideOtherPlayers()
	local characters: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer and player.Character then
			table.insert(characters, player.Character)
		end
	end
	LocalVisibility.set("players", characters, 1, true)
end

-- Bubbles would float above players who cannot be seen. Roblox can only turn them off for everyone at once;
-- messages still appear in the chat window.
local function setBubblesHidden(hidden: boolean)
	if hidden and not bubbles then
		local config = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
		if config then
			bubbles = { config = config, enabled = config.Enabled }
			config.Enabled = false
		end
	elseif not hidden and bubbles then
		bubbles.config.Enabled = bubbles.enabled
		bubbles = nil
	end
end

local function onEnded()
	conversation = nil
	Facing.stop()
	setBubblesHidden(false)
	LocalVisibility.set("players", {}, 0, true)
	LocalVisibility.set("shot", {}, 0, false)
	CameraController.setMode("topDown")
end

local function onStarted(_npcId: string, model: Model)
	local character = Players.LocalPlayer.Character
	local player = character and newSubject(character)
	local npc = newSubject(model)
	if not character or not player or not npc then
		return -- already gone, and ended follows
	end

	local scene = newScene(player, npc)
	local shots, ratings, costs = rateAll(scene, model)
	local first = ShotSelector.first(costs)
	local current: Conversation = {
		model = model,
		player = player,
		npc = npc,
		shot = shots[first],
		state = ShotSelector.start(costs[first], Config),
		sinceCheck = 0,
		fadeUntil = {},
	}
	conversation = current
	updateFades(current, ratings[first].blockers)
	hideOtherPlayers()
	setBubblesHidden(true)
	Facing.start(character, player.root, model, npc.root)
	CameraController.setMode(MODE)
end

local function update(deltaTime: number)
	-- Also after a conversation, while the NPC turns back
	Facing.step(deltaTime)

	local current = conversation
	if not current then
		return
	end
	hideOtherPlayers()
	current.sinceCheck += deltaTime
	if current.sinceCheck >= Config.checkInterval then
		local elapsed = current.sinceCheck
		current.sinceCheck = 0
		checkShot(current, elapsed)
	end
end

local function currentView(): CameraController.View?
	local current = conversation
	if not current then
		return nil
	end
	local view = ShotFraming.view(current.shot, newScene(current.player, current.npc), Config)
	return {
		position = toVector3(view.position),
		yaw = view.yaw,
		pitch = view.pitch,
		fieldOfView = Config.fieldOfView,
	}
end

function DialogueCamera.start()
	CameraController.register(MODE, { update = currentView })
	NpcInteraction.started:Connect(onStarted)
	NpcInteraction.ended:Connect(onEnded)
	-- Before CameraController, so a new shot is shown in the same frame
	RunService:BindToRenderStep("DialogueCamera", Enum.RenderPriority.Camera.Value - 1, update)
end

return DialogueCamera
