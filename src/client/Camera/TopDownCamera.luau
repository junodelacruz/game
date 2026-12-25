--!strict
-- Roblox layer for the top-down follow camera. The math lives in CameraMath.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local CameraMath = require(script.Parent.CameraMath)
local RotationInput = require(script.Parent.RotationInput)

local TopDownCamera = {}

local distance = Config.distance
-- This script outlives the character, so the yaw stays through a respawn
local yaw = CameraMath.wrapYaw(Config.yaw)
-- Kept so the camera holds still while there is no character, such as during a respawn
local focus: Vector3? = nil

local function update(deltaTime: number)
	-- Before any early return, so drags made with no character do not pile up
	yaw = CameraMath.rotate(yaw, RotationInput.step(deltaTime))

	local camera = workspace.CurrentCamera
	if not camera then
		return
	end

	-- Looked up every frame, so a respawned character is picked up automatically
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		focus = root.Position
	end

	local target = focus
	if not target then
		return
	end

	local x, y, z = CameraMath.offset(Config.pitch, yaw, distance)

	-- Set every frame because Roblox can reset these, for example on respawn
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = Config.fieldOfView
	camera.CFrame = CFrame.lookAt(target + Vector3.new(x, y, z), target)
end

local function onInputChanged(input: InputObject, gameProcessed: boolean)
	-- gameProcessed means UI used the scroll, such as a scrolling list
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseWheel then
		return
	end
	distance = CameraMath.zoom(distance, input.Position.Z, Config.zoomStep, Config.minDistance, Config.maxDistance)
end

function TopDownCamera.start()
	RotationInput.start()
	UserInputService.InputChanged:Connect(onInputChanged)
	-- Just after the Camera priority, so this runs after input and the default camera step
	RunService:BindToRenderStep("TopDownCamera", Enum.RenderPriority.Camera.Value + 1, update)
end

return TopDownCamera
