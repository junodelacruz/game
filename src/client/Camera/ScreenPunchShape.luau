--!strict
-- A screen punch at a moment. Plain numbers only.

local ScreenPunchShape = {}

export type Punch = {
	attack: number,
	life: number,
	fov: number,
	swings: number,
	blur: number,
	saturation: number,
	contrast: number,
}

-- How much of the punch shows, 0 to 1: a fast rise, then it dies out. 0 at both ends, so the picture never jumps back.
function ScreenPunchShape.strength(punch: Punch, time: number): number
	if time <= 0 or time >= punch.life then
		return 0
	end
	if time < punch.attack then
		return time / punch.attack
	end
	return (1 - (time - punch.attack) / (punch.life - punch.attack)) ^ 2
end

-- Degrees to add to the field of view: the kick, then a wobble past where it started and back
function ScreenPunchShape.fov(punch: Punch, time: number): number
	local wobble = math.cos(math.max(time - punch.attack, 0) * punch.swings * math.pi * 2)
	return punch.fov * ScreenPunchShape.strength(punch, time) * wobble
end

return ScreenPunchShape
