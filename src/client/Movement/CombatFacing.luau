--!strict
-- Turns the character to the camera's direction while the sword is drawn in combat. The only code that rotates the
-- character in combat; attacking and movement leave it alone. The rules are in FacingLogic.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Movement)
local SwordConfig = require(ReplicatedStorage.Shared.Config.Sword)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local CombatCamera = require(script.Parent.Parent.Camera.CombatCamera)
local FacingLogic = require(script.Parent.FacingLogic)

local CombatFacing = {}

local MIN_CHANGE = 0.1 -- degrees; smaller differences are not worth moving the character for

-- The humanoid whose AutoRotate is off because of this, and what it was before
local held: Humanoid? = nil
local autoRotate = true
local suspended = false -- a roll turns the character its own way

local function release()
	if held then
		held.AutoRotate = autoRotate
		held = nil
	end
end

local function update(deltaTime: number)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if suspended or not character or not humanoid or not root or not root:IsA("BasePart") then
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
		autoRotate = humanoid.AutoRotate
		humanoid.AutoRotate = false
	end

	local look = root.CFrame.LookVector
	local current = AimMath.yawOf(look.X, look.Z)
	local yaw = FacingLogic.turn(current, CombatCamera.getYaw(), Config.combatTurnRate * deltaTime)
	if math.abs(yaw - current) > MIN_CHANGE then
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(yaw), 0)
	end
end

-- While suspended the character is not turned to the camera
function CombatFacing.setSuspended(value: boolean)
	suspended = value
	if value then
		release()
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
