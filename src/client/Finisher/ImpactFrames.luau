--!strict
-- The impact frames on this screen: a held picture in two inked tones. With reduced motion there is no change of
-- brightness, only the drained color.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Finisher).impact
local Outlines = require(script.Parent.Parent.Outline.Outlines)
local ImpactShape = require(script.Parent.ImpactShape)

local ImpactFrames = {}

local STEP = "ImpactFrames"

local effect: ColorCorrectionEffect? = nil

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
	local startedAt = os.clock()

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, function()
		local name, strength = ImpactShape.at(os.clock() - startedAt, Config)
		if not name then
			clear()
			return
		end
		local tone = (Config.tones :: any)[name]
		correction.Saturation = -strength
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
