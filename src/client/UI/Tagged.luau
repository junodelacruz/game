--!strict
-- Finds UI built in Studio by its CollectionService tags. Copies still in StarterGui do not count.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Tagged = {}

-- The GuiObjects with tag that are on this player's screen
function Tagged.onScreen(tag: string): { GuiObject }
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local found: { GuiObject } = {}
	if not playerGui then
		return found
	end
	for _, object in CollectionService:GetTagged(tag) do
		if object:IsA("GuiObject") and object:IsDescendantOf(playerGui) then
			table.insert(found, object)
		end
	end
	return found
end

-- The GuiObjects with tag that are root or inside it
function Tagged.within(root: GuiObject, tag: string): { GuiObject }
	local found: { GuiObject } = {}
	for _, object in CollectionService:GetTagged(tag) do
		if object:IsA("GuiObject") and (object == root or object:IsDescendantOf(root)) then
			table.insert(found, object)
		end
	end
	return found
end

-- For text: on a TextLabel, TextButton or TextBox
function Tagged.setText(object: GuiObject, text: string)
	if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
		object.Text = text
	end
end

return Tagged
