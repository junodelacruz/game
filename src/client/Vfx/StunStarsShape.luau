--!strict
-- How the stun star moves, opens and break apart, as plain numbers. Times in seconds, angles in radians.

local StunStarsShape = {}

-- How far round the circle the star is, elapsed seconds in
function StunStarsShape.angle(elapsed: number, turns: number): number
	return elapsed * turns * math.pi * 2
end

-- Where that is from the circle's middle, on a circle leaning towards the camera by tilt: to the side, up, and towards
-- the camera
function StunStarsShape.orbit(angle: number, radius: number, tilt: number): (number, number, number)
	local out = math.sin(angle) * radius
	return math.cos(angle) * radius, -out * math.sin(tilt), out * math.cos(tilt)
end

-- The size of the star, from 0 to 1, and how far its spikes have torn off, from 0 to 1. It opens over growTime,
-- and in the last tearTime of the stun it breaks apart and shrink to nothing at its end.
function StunStarsShape.life(elapsed: number, left: number, growTime: number, tearTime: number): (number, number)
	if left <= 0 then
		return 0, 1
	end
	local grown = math.clamp(elapsed / growTime, 0, 1)
	local torn = 1 - math.clamp(left / tearTime, 0, 1)
	return grown * (1 - torn * torn), torn
end

return StunStarsShape
