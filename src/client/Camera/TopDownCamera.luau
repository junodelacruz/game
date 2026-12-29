--!strict
-- The top-down follow camera, one of the modes of CameraController. The math lives in CameraMath.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local CameraController = require(script.Parent.CameraController)
local CameraMath = require(script.Parent.CameraMath)
local GlideLogic = require(script.Parent.GlideLogic)
local RotationInput = require(script.Parent.RotationInput)

local TopDownCamera = {}

local MODE = "topDown"

local active = false

-- Not touched by other modes, so the view comes back as it was left
local distance = Config.distance
-- This script outlives the character, so the yaw stays through a respawn
local yaw = CameraMath.wrapYaw(Config.yaw)
-- Kept so the camera holds still while there is no character, such as during a respawn
local focus: Vector3? = nil

local function update(deltaTime: number): CameraController.View?
	-- Before any early return, so drags made with no character do not pile up
	yaw = CameraMath.rotate(yaw, RotationInput.step(deltaTime))

	-- Looked up every frame, so a respawned character is picked up automatically
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		focus = root.Position
	end

	local target = focus
	if not target then
		return nil
	end

	local x, y, z = CameraMath.offset(Config.pitch, yaw, distance)
	local lookYaw, lookPitch = GlideLogic.lookAngles(-x, -y, -z)
	return {
		position = target + Vector3.new(x, y, z),
		yaw = lookYaw,
		pitch = lookPitch,
		fieldOfView = Config.fieldOfView,
	}
end

local function setActive(value: boolean)
	active = value
	RotationInput.setEnabled(value)
end

local function onInputChanged(input: InputObject, gameProcessed: boolean)
	-- gameProcessed means UI used the scroll, such as a scrolling list
	if not active or gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseWheel then
		return
	end
	distance = CameraMath.zoom(distance, input.Position.Z, Config.zoomStep, Config.minDistance, Config.maxDistance)
end

function TopDownCamera.getYaw(): number
	return yaw
end

function TopDownCamera.start()
	RotationInput.start()
	UserInputService.InputChanged:Connect(onInputChanged)
	CameraController.register(MODE, { update = update, setActive = setActive })
	CameraController.setMode(MODE)
end

return TopDownCamera
