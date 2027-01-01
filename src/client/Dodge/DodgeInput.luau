--!strict
-- Left Shift rolls in combat: moves the character fast the way the movement keys point and tells the server, which
-- decides the gap between rolls, their stamina and the protection from damage. See docs/systems/dodge.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Dodge)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local DodgeRules = require(ReplicatedStorage.Shared.Dodge.DodgeRules)
local Stamina = require(ReplicatedStorage.Shared.Dodge.Stamina)
local ActionState = require(ReplicatedStorage.Shared.Combat.ActionState)
local AttackInput = require(script.Parent.Parent.Attack.AttackInput)
local CombatActions = require(script.Parent.Parent.Combat.CombatActions)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local NpcInteraction = require(script.Parent.Parent.Interaction.NpcInteraction)
local CombatMovement = require(script.Parent.Parent.Movement.CombatMovement)
local Typing = require(script.Parent.Parent.UI.Typing)
local DodgeAnimation = require(script.Parent.DodgeAnimation)
local DodgeLogic = require(script.Parent.DodgeLogic)

local DodgeInput = {}

local STEP = "DodgeRoll"

local player = Players.LocalPlayer
local startedAt: number? = nil
local stopRoll: (() -> ())? = nil -- while rolling
local stamina: Stamina.State? = nil -- this client's own copy of what the server counts

local function roll(remote: RemoteEvent): ActionState.Verdict
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return "drop"
	end
	local now = os.clock()
	local ready = DodgeLogic.canDodge({
		inCombat = CombatModeClient.isInCombat(),
		alive = humanoid.Health > 0,
		grounded = humanoid.FloorMaterial ~= Enum.Material.Air,
		seated = humanoid.Sit,
		typing = Typing.isTyping(),
		talking = NpcInteraction.isTalking(),
	})
	if not ready then
		return "drop"
	end
	if not DodgeRules.canStart(startedAt, now, Config.duration + Config.gap, 0) then
		return "wait"
	end
	-- Not remembered: a roll long after the press would surprise
	if not Stamina.canSpend(stamina, now, Config.stamina, 0) then
		return "drop"
	end

	local moveX, moveZ = CombatMovement.getDirection()
	local look = root.CFrame.LookVector
	local lookX, lookZ = AimMath.horizontal(look.X, look.Z)
	local x, z = DodgeLogic.direction(moveX, moveZ, lookX or 0, lookZ or 0)
	if not x or not z then
		return "drop"
	end
	local direction = Vector3.new(x, 0, z)

	if stopRoll then
		stopRoll() -- or its last step would hand its own speed on to this roll
	end
	startedAt = now
	stamina = Stamina.spend(stamina, now, Config.stamina)
	-- When the roll began, on the server's clock: the server counts it from here, so the trip there does not make it late
	remote:FireServer(Workspace:GetServerTimeNow())

	AttackInput.roll(Config.duration)
	CombatActions.startRoll(Config.duration, now)
	CombatMovement.setRoll(direction)
	DodgeAnimation.play(humanoid.Parent :: Model)
	root.CFrame = CFrame.lookAlong(root.Position, direction)
	-- The Humanoid moves it, so walls, enemies and slopes work as they do when running
	local walkSpeed = humanoid.WalkSpeed

	local function finish()
		stopRoll = nil
		RunService:UnbindFromRenderStep(STEP)
		-- The clip ends by itself; only a roll cut off early needs stopping
		if os.clock() - now < Config.duration then
			DodgeAnimation.stop()
		end
		humanoid.WalkSpeed = walkSpeed
		CombatMovement.setRoll(nil)
		CombatActions.finish(now)
	end

	stopRoll = finish
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Input.Value, function()
		local elapsed = os.clock() - now
		if elapsed >= Config.duration or humanoid.Health <= 0 or not root:IsDescendantOf(workspace) then
			finish()
			return
		end
		humanoid.WalkSpeed = DodgeRules.speed(elapsed, Config.distance, Config.duration, Config.startSpeed)
	end)
	return "start"
end

-- The stamina left, for StaminaBar
function DodgeInput.stamina(): number
	return Stamina.value(stamina, os.clock(), Config.stamina)
end

-- Ends a roll under way, for a stagger. Its stamina stays spent.
function DodgeInput.stop()
	if stopRoll then
		stopRoll()
	end
end

-- Waits for the server's remote, so start it last
function DodgeInput.start()
	DodgeAnimation.start()
	player.CharacterAdded:Connect(function()
		startedAt, stamina = nil, nil
	end)
	local folder = ReplicatedStorage:WaitForChild(Config.remotes.folder)
	local remote = folder:WaitForChild(Config.remotes.dodge) :: RemoteEvent

	local context = Instance.new("InputContext")
	context.Name = "DodgeInput"
	local action = Instance.new("InputAction")
	action.Name = "Dodge"
	action.Parent = context
	local binding = Instance.new("InputBinding")
	binding.KeyCode = (Enum.KeyCode :: any)[Config.key]
	binding.Parent = action
	context.Parent = ReplicatedStorage

	CombatActions.register("dodge", function()
		return roll(remote)
	end)
	action.Pressed:Connect(function()
		CombatActions.press("dodge")
	end)
end

return DodgeInput
