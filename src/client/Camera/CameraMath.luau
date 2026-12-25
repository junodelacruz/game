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

-- Keeps yaw in the range 0 up to (not including) 360
function CameraMath.wrapYaw(yawDegrees: number): number
	return yawDegrees % 360
end

function CameraMath.rotate(yawDegrees: number, deltaDegrees: number): number
	return CameraMath.wrapYaw(yawDegrees + deltaDegrees)
end

-- Yaw change for a sideways drag. Dragging right turns the view right, which lowers yaw.
function CameraMath.dragDelta(pixels: number, degreesPerPixel: number): number
	return -pixels * degreesPerPixel
end

-- Yaw change for held arrow keys. direction is 1 for right, -1 for left.
function CameraMath.keyDelta(direction: number, degreesPerSecond: number, deltaTime: number): number
	return -direction * degreesPerSecond * deltaTime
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
