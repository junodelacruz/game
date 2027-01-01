--!strict
-- Shakes the local player's camera. CameraController adds the offset to the picture only, so aiming and moving, which
-- read the camera modes, do not shake.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.CameraShake)
local ShakeLogic = require(script.Parent.ShakeLogic)

local CameraShake = {}

local current: ShakeLogic.Shake? = nil
local startedAt = 0

-- attack is one of the combo's, or a name of Config's named. Players who asked their device for less motion get none.
function CameraShake.play(attack: number | string)
	if GuiService.ReducedMotionEnabled then
		return
	end
	current = if type(attack) == "number" then Config.attacks[attack] else (Config.named :: any)[attack]
	startedAt = os.clock()
end

function CameraShake.offset(): CFrame
	local shake = current
	if not shake then
		return CFrame.identity
	end
	local time = os.clock() - startedAt
	if time >= shake.life then
		current = nil
		return CFrame.identity
	end
	local pitch, yaw, roll = ShakeLogic.offset(shake, time, Config.frequency)
	return CFrame.fromOrientation(math.rad(pitch), math.rad(yaw), math.rad(roll))
end

return CameraShake
