--!strict
-- TEMPORARY bar for the stagger meter at the bottom of the screen, built in code until the HUD (#77). It starts empty
-- and fills, and shows while it is not empty, or on red while the guard is broken. The server owns the number.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Guard)
local CombatModeClient = require(script.Parent.Parent.CombatMode.CombatModeClient)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)

local StaggerBar = {}

local function frame(parent: Instance): Frame
	local made = Instance.new("Frame")
	made.BorderSizePixel = 0
	made:SetAttribute(ScreenUI.CLICK_THROUGH, true)
	made.Parent = parent
	return made
end

function StaggerBar.start()
	local player = Players.LocalPlayer
	local look, meter = Config.bar, Config.stagger
	local color = Color3.fromRGB(table.unpack(look.color))
	local brokenColor = Color3.fromRGB(table.unpack(look.brokenColor))

	local screen = Instance.new("ScreenGui")
	screen.Name = "StaggerMeter"
	screen.ResetOnSpawn = false

	local back = frame(screen)
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -look.fromBottom)
	back.Size = UDim2.fromOffset(look.width, look.height)
	back.BackgroundColor3 = Color3.new(0, 0, 0)
	back.BackgroundTransparency = 0.5
	back.Visible = false
	local fill = frame(back)
	fill.BackgroundColor3 = color

	RunService.RenderStepped:Connect(function()
		local value = player:GetAttribute(meter.valueAttribute)
		local brokenAt = player:GetAttribute(meter.brokenAtAttribute)
		local broken = type(brokenAt) == "number" and Workspace:GetServerTimeNow() < brokenAt + meter.breakCooldown
		back.Visible = CombatModeClient.isInCombat() and type(value) == "number" and (value > 0 or broken)
		if type(value) == "number" then
			fill.Size = UDim2.fromScale(math.clamp(value / meter.max, 0, 1), 1)
			back.BackgroundColor3 = if broken then brokenColor else Color3.new(0, 0, 0)
		end
	end)
	screen.Parent = player:WaitForChild("PlayerGui")
end

return StaggerBar
