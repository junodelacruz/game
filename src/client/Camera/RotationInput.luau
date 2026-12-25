--!strict
-- Reads the inputs that turn the camera: middle mouse drag, left/right arrows and touch drag.
-- It only reports changes in yaw (degrees). The math lives in CameraMath.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local CameraMath = require(script.Parent.CameraMath)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)

local RotationInput = {}

local mouseDragging = false
-- The one finger that is turning the camera, and where it was last
local touch: InputObject? = nil
local touchX = 0

-- Degrees of yaw from drags since the last step
local pending = 0

-- The thumbstick's frame is invisible, so the normal UI check does not see it
local function isOverThumbstick(position: Vector3): boolean
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	-- Created by Roblox's own control scripts, not built in Studio
	local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("DynamicThumbstickFrame", true)
	if not frame or not frame:IsA("GuiObject") then
		return false
	end

	local corner = frame.AbsolutePosition
	local size = frame.AbsoluteSize
	return position.X >= corner.X
		and position.X <= corner.X + size.X
		and position.Y >= corner.Y
		and position.Y <= corner.Y + size.Y
end

local function endMouseDrag()
	mouseDragging = false
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
end

local function onInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton3 then
		mouseDragging = true
		-- A locked cursor keeps the drag from stopping at the edge of the screen
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
	elseif input.UserInputType == Enum.UserInputType.Touch and not touch then
		local position = input.Position
		if not isOverThumbstick(position) and not ScreenUI.blocks(position.X, position.Y) then
			touch = input
			touchX = position.X
		end
	end
end

local function onInputChanged(input: InputObject)
	if mouseDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
		pending += CameraMath.dragDelta(input.Delta.X, Config.mouseSensitivity)
	elseif input == touch then
		pending += CameraMath.dragDelta(input.Position.X - touchX, Config.touchSensitivity)
		touchX = input.Position.X
	end
end

local function onInputEnded(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton3 then
		if mouseDragging then
			endMouseDrag()
		end
	elseif input == touch then
		touch = nil
	end
end

local function isTyping(): boolean
	-- GetFocusedTextBox does not report Roblox's own text boxes, so ask the chat bar separately
	local chatBar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
	return UserInputService:GetFocusedTextBox() ~= nil or (chatBar ~= nil and chatBar.IsFocused)
end

-- -1 for left, 1 for right, 0 for neither or both
local function keyDirection(): number
	-- Arrows move the text cursor while typing
	if isTyping() then
		return 0
	end

	local direction = 0
	if UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		direction -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		direction += 1
	end
	return direction
end

function RotationInput.start()
	UserInputService.InputBegan:Connect(onInputBegan)
	UserInputService.InputChanged:Connect(onInputChanged)
	UserInputService.InputEnded:Connect(onInputEnded)
end

-- Call once per frame. Returns how far to turn the camera this frame.
function RotationInput.step(deltaTime: number): number
	if mouseDragging then
		-- The release event can be missed, for example if the window loses focus
		if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3) then
			-- Set every frame because Roblox's camera scripts also write this
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		else
			endMouseDrag()
		end
	end

	-- Keys are polled: Roblox's camera scripts can claim the arrow key events
	local delta = pending + CameraMath.keyDelta(keyDirection(), Config.keyRotationSpeed, deltaTime)
	pending = 0
	return delta
end

return RotationInput
