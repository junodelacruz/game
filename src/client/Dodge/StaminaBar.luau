--!strict
-- TEMPORARY bar for the dodge stamina, built in code until the HUD (#77). It shows while it is not full.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Dodge)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)
local DodgeInput = require(script.Parent.DodgeInput)

local StaminaBar = {}

local function frame(parent: Instance): Frame
	local made = Instance.new("Frame")
	made.BorderSizePixel = 0
	made:SetAttribute(ScreenUI.CLICK_THROUGH, true)
	made.Parent = parent
	return made
end

function StaminaBar.start()
	local look = Config.bar

	local screen = Instance.new("ScreenGui")
	screen.Name = "DodgeStamina"
	screen.ResetOnSpawn = false

	local back = frame(screen)
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -look.fromBottom)
	back.Size = UDim2.fromOffset(look.width, look.height)
	back.BackgroundColor3 = Color3.new(0, 0, 0)
	back.BackgroundTransparency = 0.5
	back.Visible = false
	local fill = frame(back)
	fill.BackgroundColor3 = Color3.fromRGB(table.unpack(look.color))

	RunService.RenderStepped:Connect(function()
		local share = DodgeInput.stamina() / Config.stamina.max
		back.Visible = share < 1
		fill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
	end)
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return StaminaBar
