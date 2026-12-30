--!strict
-- Which way an aim points. The client turns the character with it and the server hits along it.

local AimMath = {}

-- World x and z of the direction for a camera yaw in degrees; 0 looks along -Z
function AimMath.forward(yaw: number): (number, number)
	local angle = math.rad(yaw)
	return -math.sin(angle), -math.cos(angle)
end

return AimMath
