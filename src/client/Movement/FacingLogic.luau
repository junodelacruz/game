--!strict
-- When the character faces the camera, and how it turns there. Plain values only, so it can be tested without Roblox.

local FacingLogic = {}

export type Input = {
	aiming: boolean, -- the combat camera is on and aims the character (not unlocked, not ui)
	drawn: unknown, -- the character's SwordDrawn attribute
	alive: boolean,
	seated: boolean,
}

function FacingLogic.faceCamera(input: Input): boolean
	return input.aiming and input.drawn == true and input.alive and not input.seated
end

-- The next yaw on the way from current to target, the short way round and at most maxStep. All in degrees.
function FacingLogic.turn(current: number, target: number, maxStep: number): number
	local delta = (target - current + 180) % 360 - 180
	return current + math.clamp(delta, -maxStep, maxStep)
end

return FacingLogic
