--!strict
-- Pure camera math. Plain numbers only, so it runs under Lune as well as Roblox.

local CameraMath = {}

-- Returns x, y, z from the focus point to the camera.
-- Yaw 0 puts the camera on +Z; yaw 90 puts it on +X. Y is up.
function CameraMath.offset(pitchDegrees: number, yawDegrees: number, distance: number): (number, number, number)
	local pitch = math.rad(pitchDegrees)
	local yaw = math.rad(yawDegrees)

	-- Pitch splits the distance into a height and a length along the ground
	local height = distance * math.sin(pitch)
	local ground = distance * math.cos(pitch)

	-- Yaw splits the ground length into x and z
	return ground * math.sin(yaw), height, ground * math.cos(yaw)
end

-- Positive scrollSteps (wheel up) zooms in. The result stays within the limits.
function CameraMath.zoom(
	distance: number,
	scrollSteps: number,
	step: number,
	minDistance: number,
	maxDistance: number
): number
	return math.clamp(distance - scrollSteps * step, minDistance, maxDistance)
end

return CameraMath
