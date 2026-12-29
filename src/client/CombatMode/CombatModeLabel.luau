--!strict
-- A label showing the current mode, for testing in Studio. It does not exist in the live game.
-- Built in code because it is a developer tool, not part of the game's UI layout.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CombatModeClient = require(script.Parent.CombatModeClient)
local CombatModeLogic = require(script.Parent.CombatModeLogic)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)

local CombatModeLabel = {}

function CombatModeLabel.start()
	if not RunService:IsStudio() then
		return
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = "CombatModeDebug"
	screen.ResetOnSpawn = false

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 8)
	label.Size = UDim2.fromOffset(160, 24)
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.BackgroundTransparency = 0.4
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextSize = 16
	label:SetAttribute(ScreenUI.CLICK_THROUGH, true) -- so it does not swallow clicks to move
	label.Parent = screen

	CombatModeClient.observe(function(inCombat)
		label.Text = CombatModeLogic.label(inCombat)
	end)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return CombatModeLabel
