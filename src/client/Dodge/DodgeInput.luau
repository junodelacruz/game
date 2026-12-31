--!strict
-- Left Shift rolls in combat: moves the character fast the way the movement keys point and tells the server, which
-- decides the cooldown and the protection from damage. See docs/systems/dodge.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Dodge)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local DodgeRules = require(ReplicatedStorage.Shared.Dodge.DodgeRules)
local AttackInput = require(script.Parent.Parent.Attack.AttackInput)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local CombatFacing = require(script.Parent.Parent.Movement.CombatFacing)
local CombatMovement = require(script.Parent.Parent.Movement.CombatMovement)
local Typing = require(script.Parent.Parent.UI.Typing)
local DodgeAnimation = require(script.Parent.DodgeAnimation)
local DodgeLogic = require(script.Parent.DodgeLogic)

local DodgeInput = {}

local STEP = "DodgeRoll"

local player = Players.LocalPlayer
local startedAt: number? = nil
local rolling = false

local function roll(remote: RemoteEvent)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if rolling or not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	local now = os.clock()
	local ready = DodgeLogic.canDodge({
		inCombat = CombatModeClient.isInCombat(),
		alive = humanoid.Health > 0,
		grounded = humanoid.FloorMaterial ~= Enum.Material.Air,
		seated = humanoid.Sit,
		typing = Typing.isTyping(),
	})
	if not ready or not DodgeRules.canStart(startedAt, now, Config.cooldown, 0) then
		return
	end

	local moveX, moveZ = CombatMovement.getDirection()
	local look = root.CFrame.LookVector
	local lookX, lookZ = AimMath.horizontal(look.X, look.Z)
	local x, z = DodgeLogic.direction(moveX, moveZ, lookX or 0, lookZ or 0)
	if not x or not z then
		return
	end
	local direction = Vector3.new(x, 0, z)

	startedAt = now
	rolling = true
	remote:FireServer()

	AttackInput.cancel()
	AttackInput.setBlocked(true)
	CombatFacing.setSuspended(true)
	CombatMovement.setRoll(direction)
	DodgeAnimation.play(humanoid.Parent :: Model)
	root.CFrame = CFrame.lookAlong(root.Position, direction)
	-- The Humanoid moves it, so walls, enemies and slopes work as they do when running
	local walkSpeed = humanoid.WalkSpeed

	local function finish()
		RunService:UnbindFromRenderStep(STEP)
		rolling = false
		-- The clip ends by itself; only a roll cut off early needs stopping
		if os.clock() - now < Config.duration then
			DodgeAnimation.stop()
		end
		humanoid.WalkSpeed = walkSpeed
		CombatMovement.setRoll(nil)
		CombatFacing.setSuspended(false)
		AttackInput.setBlocked(false)
	end

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Input.Value, function()
		local elapsed = os.clock() - now
		if elapsed >= Config.duration or humanoid.Health <= 0 or not root:IsDescendantOf(workspace) then
			finish()
			return
		end
		humanoid.WalkSpeed = DodgeRules.speed(elapsed, Config.distance, Config.duration, Config.startSpeed)
	end)
end

-- Waits for the server's remote, so start it last
function DodgeInput.start()
	DodgeAnimation.start()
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

	action.Pressed:Connect(function()
		roll(remote)
	end)
end

return DodgeInput
