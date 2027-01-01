--!strict
-- The impact frames on this screen: a held picture in two inked tones with a red cut across it. With reduced motion
-- there is no change of brightness, only the drained color and the cut.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Finisher).impact
local Outlines = require(script.Parent.Parent.Outline.Outlines)
local ImpactShape = require(script.Parent.ImpactShape)

local ImpactFrames = {}

local STEP = "ImpactFrames"

local effect: ColorCorrectionEffect? = nil
local gui: ScreenGui? = nil

local function color(value: { number }): Color3
	return Color3.fromRGB(value[1], value[2], value[3])
end

local function clear()
	RunService:UnbindFromRenderStep(STEP)
	Outlines.setSilhouette({}, nil)
	if effect then
		effect:Destroy()
		effect = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
end

local function newCut(): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = "ImpactFrames"
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 20

	local cut = Instance.new("Frame")
	cut.Name = "Cut"
	cut.AnchorPoint = Vector2.new(0.5, 0.5)
	cut.Position = UDim2.fromScale(0.5, 0.5)
	cut.Size = UDim2.new(1.5, 0, 0, Config.slash.thickness)
	cut.Rotation = Config.slash.angle
	cut.BorderSizePixel = 0
	cut.BackgroundColor3 = color(Config.slash.color)
	-- It thins to nothing at both ends
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 0),
		NumberSequenceKeypoint.new(0.65, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = cut
	cut.Parent = screen
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return screen
end

-- figures are the two models drawn as flat silhouettes
function ImpactFrames.play(figures: { Instance })
	clear()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local calm = GuiService.ReducedMotionEnabled
	local correction = Instance.new("ColorCorrectionEffect")
	correction.Name = "ImpactFrames"
	correction.Parent = camera
	effect = correction
	local cut = newCut()
	gui = cut
	local line = cut:FindFirstChild("Cut") :: Frame
	local startedAt = os.clock()

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, function()
		local name, strength = ImpactShape.at(os.clock() - startedAt, Config)
		if not name then
			clear()
			return
		end
		local tone = (Config.tones :: any)[name]
		correction.Saturation = -strength
		line.BackgroundTransparency = 1 - strength
		if calm then
			return
		end
		correction.Brightness = tone.brightness * strength
		correction.Contrast = tone.contrast * strength
		correction.TintColor = Color3.new(1, 1, 1):Lerp(color(tone.tint), strength)
		-- Silhouettes only while the frames hold
		Outlines.setSilhouette(if strength >= 1 then figures else {}, color(tone.figure))
	end)
end

ImpactFrames.stop = clear

return ImpactFrames
