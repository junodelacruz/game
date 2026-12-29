--!strict
-- Is there UI at a screen position? Shared by every input that must not act through the UI.

local Players = game:GetService("Players")

local MoveLogic = require(script.Parent.Parent.Movement.MoveLogic)

local ScreenUI = {}

-- Set this attribute to true on a visible element that clicks and taps should pass through
ScreenUI.CLICK_THROUGH = "ClickThrough"

local function findThumbstick(): GuiObject?
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	-- Created by Roblox's own control scripts, not built in Studio
	local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("DynamicThumbstickFrame", true)
	return if frame and frame:IsA("GuiObject") then frame else nil
end

-- The thumbstick's frame is invisible, so blocks does not see it.
-- For both functions, x and y are GUI coordinates, which start below the top bar (like InputObject.Position)
function ScreenUI.isOverThumbstick(x: number, y: number): boolean
	local frame = findThumbstick()
	if not frame then
		return false
	end
	local corner = frame.AbsolutePosition
	local size = frame.AbsoluteSize
	return x >= corner.X and x <= corner.X + size.X and y >= corner.Y and y <= corner.Y + size.Y
end

-- ignoreThumbstick is for taps, which may land on the thumbstick's own images
function ScreenUI.blocks(x: number, y: number, ignoreThumbstick: boolean?): boolean
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end

	local thumbstick = if ignoreThumbstick then findThumbstick() else nil
	for _, object in playerGui:GetGuiObjectsAtPosition(x, y) do
		if thumbstick and (object == thumbstick or object:IsDescendantOf(thumbstick)) then
			continue
		end
		if object:GetAttribute(ScreenUI.CLICK_THROUGH) then
			continue
		end
		local content = 1
		if (object:IsA("ImageLabel") or object:IsA("ImageButton")) and object.Image ~= "" then
			content = object.ImageTransparency
		elseif (object:IsA("TextLabel") or object:IsA("TextButton")) and object.Text ~= "" then
			content = object.TextTransparency
		end
		local interactive = object:IsA("GuiButton") or object.Active
		if MoveLogic.blocksClick(interactive, object.BackgroundTransparency, content) then
			return true
		end
	end
	return false
end

return ScreenUI
