--!strict
-- A blow that matters, on your own screen: the shake and the warp of the same name, from Config/CameraShake and
-- Config/ScreenPunch. CameraController adds the field of view; the blur and color are effects on the camera.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.ScreenPunch)
local CameraShake = require(script.Parent.CameraShake)
local ScreenPunchShape = require(script.Parent.ScreenPunchShape)

local ScreenPunch = {}

local STEP = "ScreenPunch"

local current: ScreenPunchShape.Punch? = nil
local startedAt = 0
local blur: BlurEffect? = nil
local correction: ColorCorrectionEffect? = nil

local function clear()
	RunService:UnbindFromRenderStep(STEP)
	current = nil
	if blur then
		blur:Destroy()
		blur = nil
	end
	if correction then
		correction:Destroy()
		correction = nil
	end
end

-- A new one replaces the last. Players who asked their device for less motion get only the drained color.
function ScreenPunch.play(name: string)
	CameraShake.play(name)
	local punch = Config[name]
	local camera = Workspace.CurrentCamera
	if not punch or not camera then
		return
	end
	clear()
	current = punch
	startedAt = os.clock()
	local calm = GuiService.ReducedMotionEnabled

	local color = Instance.new("ColorCorrectionEffect")
	color.Name = STEP
	color.Saturation = 0
	color.Parent = camera
	correction = color
	local soft: BlurEffect? = nil
	if not calm and punch.blur > 0 then
		local made = Instance.new("BlurEffect")
		made.Name = STEP
		made.Size = 0
		made.Parent = camera
		soft, blur = made, made
	end

	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 3, function()
		local time = os.clock() - startedAt
		if time >= punch.life then
			clear()
			return
		end
		local strength = ScreenPunchShape.strength(punch, time)
		color.Saturation = punch.saturation * strength
		if not calm then
			color.Contrast = punch.contrast * strength
		end
		if soft then
			soft.Size = punch.blur * strength
		end
	end)
end

-- Degrees to add to the camera's field of view now
function ScreenPunch.fieldOfView(): number
	local punch = current
	if not punch or GuiService.ReducedMotionEnabled then
		return 0
	end
	return ScreenPunchShape.fov(punch, os.clock() - startedAt)
end

ScreenPunch.stop = clear

return ScreenPunch
