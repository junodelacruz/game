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

-- For a hit by one attack of the combo. Players who asked their device for less motion get none.
function CameraShake.play(attack: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	current = Config.attacks[attack]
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
