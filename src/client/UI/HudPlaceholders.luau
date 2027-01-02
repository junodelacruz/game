--!strict
-- TEMPORARY plain widgets, built in code for each HUD widget until one is built in Studio. Hud drives them exactly as
-- it drives a Studio element, through the same tags.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Hud)

local HudPlaceholders = {}

local function color(rgb: { number }): Color3
	return Color3.fromRGB(table.unpack(rgb))
end

local function atBottom(object: GuiObject, fromBottom: number)
	object.AnchorPoint = Vector2.new(0.5, 1)
	object.Position = UDim2.new(0.5, 0, 1, -fromBottom)
end

local function fill(parent: Instance, rgb: { number }): Frame
	local made = Instance.new("Frame")
	made.BorderSizePixel = 0
	made.BackgroundColor3 = color(rgb)
	made.Size = UDim2.fromScale(1, 1)
	CollectionService:AddTag(made, Config.fillTag)
	made.Parent = parent
	return made
end

local function bar(look: { width: number, height: number, fromBottom: number, color: { number } }): Frame
	local back = Instance.new("Frame")
	atBottom(back, look.fromBottom)
	back.Size = UDim2.fromOffset(look.width, look.height)
	back.BorderSizePixel = 0
	back.BackgroundColor3 = Color3.new(0, 0, 0)
	back.BackgroundTransparency = 0.5
	fill(back, look.color)
	return back
end

local function label(width: number, textSize: number, rgb: { number }): TextLabel
	local made = Instance.new("TextLabel")
	made.Size = UDim2.fromOffset(width, textSize + 6)
	made.BackgroundTransparency = 1
	made.Font = Enum.Font.GothamBold
	made.TextSize = textSize
	made.TextColor3 = color(rgb)
	made.TextStrokeTransparency = 0.4
	CollectionService:AddTag(made, Config.textTag)
	return made
end

-- The placeholder of each widget tag that has one. Health has none: Roblox's own bar stands in.
function HudPlaceholders.build(): { [string]: GuiObject }
	local looks = Config.placeholder

	local stamina = bar(looks.stamina)

	local stagger = bar(looks.stagger)
	local brokenColor = color(looks.stagger.brokenColor)
	stagger:GetAttributeChangedSignal(Config.attributes.state):Connect(function()
		local broken = stagger:GetAttribute(Config.attributes.state) == "broken"
		stagger.BackgroundColor3 = if broken then brokenColor else Color3.new(0, 0, 0)
	end)

	local dash = label(looks.dash.width, looks.dash.textSize, looks.dash.color)
	atBottom(dash, looks.dash.fromBottom)
	local cooldown = fill(dash, looks.dash.color) -- shrinks as the cooldown runs out
	cooldown.AnchorPoint = Vector2.new(0.5, 0)
	cooldown.Position = UDim2.fromScale(0.5, 1)
	cooldown.Size = UDim2.new(1, 0, 0, looks.dash.barHeight)

	local built: { [string]: GuiObject } = {
		[Config.widgets.stamina] = stamina,
		[Config.widgets.stagger] = stagger,
		[Config.widgets.dash] = dash,
	}
	if RunService:IsStudio() then
		local combat = label(looks.combat.width, looks.combat.textSize, looks.combat.color)
		combat.AnchorPoint = Vector2.new(0, 0.5)
		combat.Position = UDim2.new(0, 16, 0.5, 0)
		combat.TextXAlignment = Enum.TextXAlignment.Left
		built[Config.widgets.combat] = combat
	end

	local screen = Instance.new("ScreenGui")
	screen.Name = "HudPlaceholders"
	screen.ResetOnSpawn = false
	for _, widget in built do
		widget.Visible = false
		widget.Parent = screen
	end
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return built
end

return HudPlaceholders
