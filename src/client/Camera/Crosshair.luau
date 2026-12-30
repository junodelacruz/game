--!strict
-- A dot in the middle of the screen while the camera aims the character. Built in code until the HUD (#77).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)

local Crosshair = {}

local SETTINGS = Config.combat.dot

local dot: Frame? = nil

function Crosshair.setVisible(visible: boolean)
	if dot then
		dot.Visible = visible
	end
end

function Crosshair.start()
	local screen = Instance.new("ScreenGui")
	screen.Name = "Crosshair"
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.None -- so the middle is the camera's middle, not below the top bar

	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromOffset(SETTINGS.size, SETTINGS.size)
	frame.BackgroundColor3 = SETTINGS.color
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame:SetAttribute(ScreenUI.CLICK_THROUGH, true)

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	local outline = Instance.new("UIStroke")
	outline.Color = SETTINGS.outlineColor -- keeps it visible against bright things
	outline.Parent = frame

	frame.Parent = screen
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	dot = frame
end

return Crosshair
