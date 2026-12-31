--!strict
-- How the stun stars move and open and break apart, as plain numbers. Times in seconds, angles in radians.

local StunStarsShape = {}

-- Where on the circle star index of count is, elapsed seconds in
function StunStarsShape.angle(index: number, count: number, elapsed: number, turns: number): number
	return ((index - 1) / count + elapsed * turns) * math.pi * 2
end

-- The size of the stars, from 0 to 1, and how far their spikes have torn off, from 0 to 1. They open over growTime,
-- and in the last tearTime of the stun they break apart and shrink to nothing at its end.
function StunStarsShape.life(elapsed: number, left: number, growTime: number, tearTime: number): (number, number)
	if left <= 0 then
		return 0, 1
	end
	local grown = math.clamp(elapsed / growTime, 0, 1)
	local torn = 1 - math.clamp(left / tearTime, 0, 1)
	return grown * (1 - torn * torn), torn
end

-- A speck's size, from 0 to 1: it comes and goes, each at its own moment
function StunStarsShape.twinkle(index: number, elapsed: number, perSecond: number): number
	return math.max(0, math.sin((elapsed * perSecond + index * 0.37) * math.pi * 2))
end

return StunStarsShape
