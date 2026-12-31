--!strict
-- The dash swing's cooldown, and when a click would dash, at the bottom of the screen. Built in code, like the
-- targets' health bars; it says nothing while there is nothing to say.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Attack)
local DashRules = require(ReplicatedStorage.Shared.Attack.DashRules)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)

local DashView = {}

-- read returns the cooldown left and whether a click now would dash
function DashView.start(read: () -> (number, boolean))
	local display = Config.dash.display
	local color = Color3.fromRGB(table.unpack(display.color))

	local screen = Instance.new("ScreenGui")
	screen.Name = "DashSwing"
	screen.ResetOnSpawn = false

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -display.fromBottom)
	label.Size = UDim2.fromOffset(display.width, display.textSize + 6)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = display.textSize
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.Visible = false
	label:SetAttribute(ScreenUI.CLICK_THROUGH, true)
	label.Parent = screen

	-- Shrinks as the cooldown runs out
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.fromScale(0.5, 1)
	bar.BorderSizePixel = 0
	bar.BackgroundColor3 = color
	bar:SetAttribute(ScreenUI.CLICK_THROUGH, true)
	bar.Parent = label

	RunService.RenderStepped:Connect(function()
		local left, ready = read()
		local text = DashRules.label(left, ready)
		label.Visible = text ~= nil
		label.Text = text or ""
		bar.Size = UDim2.new(left / Config.dash.cooldown, 0, 0, display.barHeight)
	end)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return DashView
