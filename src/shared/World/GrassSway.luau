--!strict
-- How far a clump of grass leans. Pure math; the client applies it.

export type Settings = {
	windDirection: { x: number, z: number },
	swayAngle: number,
	leanAngle: number,
	speed: number,
	waveLength: number,
	pushRadius: number,
	pushAngle: number,
}

local GrassSway = {}

-- Returns the lean toward +X and toward +Z, in radians. The player's position is optional.
function GrassSway.tilt(
	settings: Settings,
	x: number,
	z: number,
	time: number,
	playerX: number?,
	playerZ: number?
): (number, number)
	local windX, windZ = settings.windDirection.x, settings.windDirection.z
	local length = math.sqrt(windX * windX + windZ * windZ)
	windX, windZ = windX / length, windZ / length

	-- The wave travels downwind, so a gust can be seen crossing a field
	local along = x * windX + z * windZ
	local phase = time * settings.speed - along / settings.waveLength * math.pi * 2
	local angle = math.rad(settings.leanAngle + settings.swayAngle * math.sin(phase))
	local tiltX, tiltZ = windX * angle, windZ * angle

	if playerX and playerZ then
		local awayX, awayZ = x - playerX, z - playerZ
		local distance = math.sqrt(awayX * awayX + awayZ * awayZ)
		if distance < settings.pushRadius and distance > 0.001 then
			local push = math.rad(settings.pushAngle) * (1 - distance / settings.pushRadius)
			tiltX += awayX / distance * push
			tiltZ += awayZ / distance * push
		end
	end

	return tiltX, tiltZ
end

return GrassSway
