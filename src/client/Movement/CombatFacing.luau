--!strict
-- Turns the character to the camera's direction while the sword is drawn in combat. The only code that rotates the
-- character in combat; attacking and movement leave it alone. The rules are in FacingLogic.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Movement)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local CombatActions = require(script.Parent.Parent.Combat.CombatActions)
local CombatCamera = require(script.Parent.Parent.Camera.CombatCamera)
local AutoRotate = require(script.Parent.AutoRotate)
local FacingLogic = require(script.Parent.FacingLogic)

local CombatFacing = {}

local MIN_CHANGE = 0.01 -- degrees; smaller differences are not worth moving the character for

local HOLD = "combatFacing"

-- The humanoid this is keeping from turning by itself
local held: Humanoid? = nil
local follow = FacingLogic.rest()

local function release()
	if held then
		AutoRotate.release(held, HOLD)
		held = nil
	end
	follow = FacingLogic.rest()
end

local function update(deltaTime: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	-- A roll turns the character its own way
	if CombatActions.isRolling() or not character or not humanoid or not root or not root:IsA("BasePart") then
		release()
		return
	end

	local facing = FacingLogic.faceCamera({
		aiming = CombatCamera.isAiming(),
		drawn = character:GetAttribute(SwordConfig.drawnAttribute),
		alive = humanoid.Health > 0,
		seated = humanoid.Sit,
	})
	if not facing then
		release()
		return
	end
	if held ~= humanoid then
		release()
		held = humanoid
		AutoRotate.hold(humanoid, HOLD)
	end

	local look = root.CFrame.LookVector
	local current = AimMath.yawOf(look.X, look.Z)
	local acting = CombatActions.isAttacking() or CombatActions.isCharging() or CombatActions.isGuarding()
	local yaw
	yaw, follow = FacingLogic.follow(
		follow,
		current,
		CombatCamera.getYaw(),
		deltaTime,
		acting,
		humanoid.MoveDirection.Magnitude > 0,
		Config.combatTurn
	)
	if math.abs(yaw - current) > MIN_CHANGE then
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(yaw), 0)
	end
end

-- True while the character is being kept facing the camera
function CombatFacing.isFacing(): boolean
	return held ~= nil
end

function CombatFacing.start()
	-- Before the attack's step, so the step goes the way the character faces this frame
	RunService:BindToRenderStep("CombatFacing", Enum.RenderPriority.Character.Value - 1, update)
end

return CombatFacing
