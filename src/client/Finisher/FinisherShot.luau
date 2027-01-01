--!strict
-- Where the finisher's camera is and which way it looks. Pure, with tests. Positions are plain numbers; the ground is
-- flat between the two.

local FinisherShot = {}

export type Settings = {
	side: number,
	back: number,
	height: number,
	focus: number,
	focusHeight: number,
	push: number,
}

export type Shot = { x: number, y: number, z: number, yaw: number, pitch: number }

-- From the attacker at x, y, z, facing forwardX, forwardZ (one long) at an enemy distance away. side is 1 for the
-- attacker's right and -1 for the left. progress, 0 to 1, moves the camera in.
function FinisherShot.at(
	x: number,
	y: number,
	z: number,
	forwardX: number,
	forwardZ: number,
	distance: number,
	side: number,
	progress: number,
	settings: Settings
): Shot
	local rightX, rightZ = -forwardZ, forwardX
	local lookX = x + forwardX * distance * settings.focus
	local lookY = y + settings.focusHeight
	local lookZ = z + forwardZ * distance * settings.focus
	local near = 1 - settings.push * math.clamp(progress, 0, 1)
	local cameraX = lookX + (rightX * side * settings.side - forwardX * settings.back) * near
	local cameraY = lookY + settings.height * near
	local cameraZ = lookZ + (rightZ * side * settings.side - forwardZ * settings.back) * near
	local dx, dy, dz = lookX - cameraX, lookY - cameraY, lookZ - cameraZ
	return {
		x = cameraX,
		y = cameraY,
		z = cameraZ,
		-- As CFrame.fromOrientation reads them: looking down -Z at a yaw of 0, and down at a negative pitch
		yaw = math.atan2(-dx, -dz),
		pitch = math.atan2(dy, math.sqrt(dx * dx + dz * dz)),
	}
end

-- How far behind the attacker the camera is at a time: it swings forward for the wipe
function FinisherShot.back(
	time: number,
	settings: { back: number, wipeBack: number, swingAt: number, swingTime: number }
): number
	local t = math.clamp((time - settings.swingAt) / settings.swingTime, 0, 1)
	return settings.back + (settings.wipeBack - settings.back) * t * t * (3 - 2 * t)
end

return FinisherShot
