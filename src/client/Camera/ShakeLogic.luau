--!strict
-- How far a shake turns the camera at a moment. Plain numbers only.

local ShakeLogic = {}

export type Shake = { pitch: number, yaw: number, roll: number, life: number }

-- The share of full strength at a time: it swings to and fro, and dies out. It starts and ends at 0, so the camera
-- never jumps.
local function swing(time: number, life: number, frequency: number): number
	if time <= 0 or time >= life then
		return 0
	end
	local left = 1 - time / life
	return math.sin(time * frequency * math.pi * 2) * left * left
end

-- Pitch, yaw and roll. Yaw and roll swing a little slower than pitch, so that it is not one straight line.
function ShakeLogic.offset(shake: Shake, time: number, frequency: number): (number, number, number)
	return shake.pitch * swing(time, shake.life, frequency),
		shake.yaw * swing(time, shake.life, frequency * 0.85),
		shake.roll * swing(time, shake.life, frequency * 0.7)
end

return ShakeLogic
