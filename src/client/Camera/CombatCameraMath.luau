--!strict
-- Pure math for the third-person camera. Angles are in degrees, with the same meaning as CameraMath.

local CombatCameraMath = {}

-- The new yaw and pitch after the mouse moved. Right turns right, and down looks down.
function CombatCameraMath.look(
	yaw: number,
	pitch: number,
	deltaX: number,
	deltaY: number,
	sensitivity: number,
	minPitch: number,
	maxPitch: number
): (number, number)
	return (yaw - deltaX * sensitivity) % 360, math.clamp(pitch + deltaY * sensitivity, minPitch, maxPitch)
end

-- The shown angle on the way to the wanted one, the short way round. It closes the same share of the difference in
-- the same time at any frame rate.
function CombatCameraMath.smooth(current: number, target: number, smoothTime: number, deltaTime: number): number
	if smoothTime <= 0 then
		return target
	end
	local difference = (target - current + 180) % 360 - 180
	return current + difference * (1 - math.exp(-deltaTime / smoothTime))
end

-- How far out the camera is this frame. A wall moves it in at once, so it is never inside one; it goes back
-- out gradually. current is nil on the first frame.
function CombatCameraMath.follow(current: number?, allowed: number, speed: number, deltaTime: number): number
	if not current or allowed <= current then
		return allowed
	end
	return math.min(allowed, current + speed * deltaTime)
end

-- x and z of a step to the camera's right
function CombatCameraMath.shoulder(yaw: number, distance: number): (number, number)
	local angle = math.rad(yaw)
	return distance * math.cos(angle), -distance * math.sin(angle)
end

return CombatCameraMath
