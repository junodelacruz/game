--!strict
-- Is there UI at a screen position? Shared by every input that must not act through the UI.

local Players = game:GetService("Players")

local MoveLogic = require(script.Parent.Parent.Movement.MoveLogic)

local ScreenUI = {}

-- x and y are GUI coordinates, which start below the top bar (like InputObject.Position)
function ScreenUI.blocks(x: number, y: number): boolean
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end

	for _, object in playerGui:GetGuiObjectsAtPosition(x, y) do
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
