--!strict
-- The third-person camera in combat, one of the modes of CameraController. The mouse is locked and turns the
-- camera, except in ui mode, where the cursor is free and only a middle mouse drag turns it. The unlock key stops
-- the camera aiming the character. The modes are in CursorModeLogic.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local CameraCollision = require(script.Parent.CameraCollision)
local CameraController = require(script.Parent.CameraController)
local CameraMath = require(script.Parent.CameraMath)
local CombatCameraMath = require(script.Parent.CombatCameraMath)
local Crosshair = require(script.Parent.Crosshair)
local CursorModeLogic = require(script.Parent.CursorModeLogic)
local GlideLogic = require(script.Parent.GlideLogic)
local LocalVisibility = require(script.Parent.LocalVisibility)
local RotationInput = require(script.Parent.RotationInput)
local TopDownCamera = require(script.Parent.TopDownCamera)

local CombatCamera = {}

local MODE = "combat"
local SETTINGS = Config.combat

local active = false
local cursor = CursorModeLogic.new()
local yaw = 0
local pitch = SETTINGS.startPitch
-- What the view shows, which eases toward yaw and pitch
local shownYaw = yaw
local shownPitch = pitch
-- Where the camera and cursor were when it was last left, so a conversation returns to them
local kept: { yaw: number, pitch: number, cursor: CursorModeLogic.State }? = nil
local focus: Vector3? = nil
local distance: number? = nil -- from the pivot, shorter than usual near a wall

local function fadeCharacter(character: Model?)
	LocalVisibility.set("combat", if character then { character } else {}, Config.fadedTransparency, false)
end

local function releaseCursor()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
end

local function isMouseLocked(): boolean
	return active and CursorModeLogic.locksMouse(cursor.mode)
end

local function isAiming(): boolean
	return active and CursorModeLogic.aimsWithCamera(cursor.mode)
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

	shownYaw = CombatCameraMath.smooth(shownYaw, yaw, SETTINGS.smoothTime, deltaTime)
	shownPitch = CombatCameraMath.smooth(shownPitch, pitch, SETTINGS.smoothTime, deltaTime)
	local sideX, sideZ = CombatCameraMath.shoulder(shownYaw, SETTINGS.shoulderOffset)
	local x, y, z = CameraMath.offset(shownPitch, shownYaw, SETTINGS.distance)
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
	distance = nil
	if value then
		local view = kept
		kept = nil
		-- Otherwise start on the same side as the top-down view, so forward is still up the screen
		yaw = if view then view.yaw else TopDownCamera.getYaw()
		pitch = if view then view.pitch else SETTINGS.startPitch
		cursor = if view then view.cursor else CursorModeLogic.new()
		shownYaw, shownPitch = yaw, pitch
	else
		kept = { yaw = yaw, pitch = pitch, cursor = cursor }
		cursor = CursorModeLogic.new()
		fadeCharacter(nil)
		releaseCursor()
	end
	RotationInput.setEnabled(value and not CursorModeLogic.locksMouse(cursor.mode))
	Crosshair.setVisible(isAiming())
end

-- Combat is over, so the next time starts from the top-down view again
function CombatCamera.forgetView()
	kept = nil
end

-- Every frame and after everything else, because other scripts also write MouseBehavior
local function holdCursor()
	if isMouseLocked() then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
	end
end

local function setCursor(state: CursorModeLogic.State)
	local wasLocked = CursorModeLogic.locksMouse(cursor.mode)
	cursor = state
	local locked = CursorModeLogic.locksMouse(cursor.mode)
	Crosshair.setVisible(isAiming())
	-- Only on a change, so switching between locked and unlocked leaves the mouse alone
	if locked ~= wasLocked then
		RotationInput.setEnabled(not locked)
		if not locked then
			releaseCursor()
		end
	end
end

local function bindKey(
	context: InputContext,
	name: string,
	key: string,
	press: (CursorModeLogic.State) -> CursorModeLogic.State
)
	local action = Instance.new("InputAction")
	action.Name = name
	action.Parent = context
	local binding = Instance.new("InputBinding")
	binding.KeyCode = (Enum.KeyCode :: any)[key]
	binding.Parent = action
	action.Pressed:Connect(function()
		if active then
			setCursor(press(cursor))
		end
	end)
end

local function onInputChanged(input: InputObject)
	if isMouseLocked() and input.UserInputType == Enum.UserInputType.MouseMovement then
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

-- True while the combat camera is on and the mouse is locked to it, aiming or not
function CombatCamera.isMouseLocked(): boolean
	return isMouseLocked()
end

-- True while the combat camera is on and aims the character
function CombatCamera.isAiming(): boolean
	return isAiming()
end

function CombatCamera.start()
	Crosshair.start()

	local context = Instance.new("InputContext")
	context.Name = "CombatCamera"
	bindKey(context, "ToggleUnlock", SETTINGS.unlockKey, CursorModeLogic.pressUnlock)
	bindKey(context, "ToggleUi", SETTINGS.uiKey, CursorModeLogic.pressUi)
	context.Parent = ReplicatedStorage

	UserInputService.InputChanged:Connect(onInputChanged)
	RunService:BindToRenderStep("CombatCursor", Enum.RenderPriority.Camera.Value + 6, holdCursor)
	CameraController.register(MODE, { update = update, setActive = setActive })
end

return CombatCamera
