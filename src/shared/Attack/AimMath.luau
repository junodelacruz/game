--!strict
-- Which way something faces, on the ground. The client turns the character to the camera with it, and the server
-- hits along the way the character faces.

local AimMath = {}

-- The yaw in degrees of a world direction; 0 looks along -Z, as the camera's does
function AimMath.yawOf(x: number, z: number): number
	return math.deg(math.atan2(-x, -z))
end

-- A direction's x and z, one long. nil if it points straight up or down.
function AimMath.horizontal(x: number, z: number): (number?, number?)
	local length = math.sqrt(x * x + z * z)
	if length < 1e-6 then
		return nil, nil
	end
	return x / length, z / length
end

return AimMath
