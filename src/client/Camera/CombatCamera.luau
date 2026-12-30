--!strict
-- The third-person camera in combat, one of the modes of CameraController. The mouse is locked and turns the
-- camera. The cursor key frees the cursor, and then only a middle mouse drag turns it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local CameraCollision = require(script.Parent.CameraCollision)
local CameraController = require(script.Parent.CameraController)
local CameraMath = require(script.Parent.CameraMath)
local CombatCameraMath = require(script.Parent.CombatCameraMath)
local GlideLogic = require(script.Parent.GlideLogic)
local LocalVisibility = require(script.Parent.LocalVisibility)
local RotationInput = require(script.Parent.RotationInput)
local TopDownCamera = require(script.Parent.TopDownCamera)

local CombatCamera = {}

local MODE = "combat"
local SETTINGS = Config.combat

local active = false
local cursorFree = false
local yaw = 0
local pitch = SETTINGS.startPitch
local focus: Vector3? = nil
local distance: number? = nil -- from the pivot, shorter than usual near a wall

local function fadeCharacter(character: Model?)
	LocalVisibility.set("combat", if character then { character } else {}, Config.fadedTransparency, false)
end

local function releaseCursor()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
end

local function update(deltaTime: number): CameraController.View?
	yaw = CameraMath.rotate(yaw, RotationInput.step(deltaTime))

	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		focus = root.Position
	end
	local target = focus
	if not target then
		return nil
	end

	local sideX, sideZ = CombatCameraMath.shoulder(yaw, SETTINGS.shoulderOffset)
	local x, y, z = CameraMath.offset(pitch, yaw, SETTINGS.distance)
	local lookYaw, lookPitch = GlideLogic.lookAngles(-x, -y, -z)
	-- The pivot is inside the character's outline, so it is never behind a wall
	local pivot = target + Vector3.new(0, SETTINGS.focusHeight, 0)
	local offset = Vector3.new(sideX + x, y, sideZ + z)
	local allowed = CameraCollision.distance(pivot, offset, SETTINGS.collisionRadius)
	local out = CombatCameraMath.follow(distance, allowed, SETTINGS.returnSpeed, deltaTime)
	distance = out
	fadeCharacter(if out < SETTINGS.fadeDistance then character else nil)

	return {
		position = pivot + offset.Unit * out,
		yaw = lookYaw,
		pitch = lookPitch,
		fieldOfView = SETTINGS.fieldOfView,
	}
end

local function setActive(value: boolean)
	active = value
	cursorFree = false
	distance = nil
	RotationInput.setEnabled(false)
	if value then
		-- Start on the same side as the top-down view, so forward is still up the screen
		yaw = TopDownCamera.getYaw()
		pitch = SETTINGS.startPitch
	else
		fadeCharacter(nil)
		releaseCursor()
	end
end

-- Every frame and after everything else, because other scripts also write MouseBehavior
local function holdCursor()
	if active and not cursorFree then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	end
end

local function toggleCursor()
	if not active then
		return
	end
	cursorFree = not cursorFree
	RotationInput.setEnabled(cursorFree)
	if cursorFree then
		releaseCursor()
	end
end

local function onInputChanged(input: InputObject)
	if active and not cursorFree and input.UserInputType == Enum.UserInputType.MouseMovement then
		yaw, pitch = CombatCameraMath.look(
			yaw,
			pitch,
			input.Delta.X,
			input.Delta.Y,
			SETTINGS.mouseSensitivity,
			SETTINGS.minPitch,
			SETTINGS.maxPitch
		)
	end
end

-- Which way the camera faces, in degrees, for movement
function CombatCamera.getYaw(): number
	return yaw
end

-- True while the combat camera is on and the mouse is locked to it
function CombatCamera.isAiming(): boolean
	return active and not cursorFree
end

function CombatCamera.start()
	local context = Instance.new("InputContext")
	context.Name = "CombatCamera"
	local action = Instance.new("InputAction")
	action.Name = "ToggleCursor"
	action.Parent = context
	local binding = Instance.new("InputBinding")
	binding.KeyCode = (Enum.KeyCode :: any)[SETTINGS.cursorKey]
	binding.Parent = action
	context.Parent = ReplicatedStorage
	action.Pressed:Connect(toggleCursor)

	UserInputService.InputChanged:Connect(onInputChanged)
	RunService:BindToRenderStep("CombatCursor", Enum.RenderPriority.Camera.Value + 6, holdCursor)
	CameraController.register(MODE, { update = update, setActive = setActive })
end

return CombatCamera
