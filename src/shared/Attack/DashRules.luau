--!strict
-- The dash swing: when a run forwards is long enough for it, and its cooldown. Plain values only, with the time and position
-- passed in. The client and the server each measure the run themselves with these rules.

local DashRules = {}

export type Settings = {
	minSpeed: number, -- studs per second; slower than this is not running
	maxSpeed: number, -- faster than this is a teleport, not a run
	stopGrace: number, -- seconds a run survives standing still, for a turn or a late position
	forwardHalfAngle: number, -- degrees; moving further than this from the facing is not running forwards
	offGrace: number, -- seconds a run survives moving another way, for a quick turn of the camera
}

-- A character's run so far, from where it was at the last sample
export type Run = {
	x: number,
	z: number,
	at: number,
	since: number?, -- when the run under way began; nil when not running
	movedAt: number?, -- the last sample that was moving
	distance: number, -- studs covered since then
	offSince: number?, -- moving, but not forwards, since then
}

local function standing(x: number, z: number, at: number): Run
	return table.freeze({ x = x, z = z, at = at, distance = 0 })
end

-- The run after seeing the character at x, z, facing faceX, faceZ (one long). Pass nil to begin afresh, as after an
-- attack. keys is false when the side that can see them says forward is not what is held.
function DashRules.sample(
	run: Run?,
	x: number,
	z: number,
	now: number,
	settings: Settings,
	faceX: number,
	faceZ: number,
	keys: boolean?
): Run
	if not run then
		return standing(x, z, now)
	end
	local elapsed = now - run.at
	if elapsed <= 0 then
		return run
	end
	local moved = math.sqrt((x - run.x) ^ 2 + (z - run.z) ^ 2)
	local speed = moved / elapsed
	if speed > settings.maxSpeed then
		return standing(x, z, now)
	end
	if speed >= settings.minSpeed then
		local along = ((x - run.x) * faceX + (z - run.z) * faceZ) / moved
		if keys == false or along < math.cos(math.rad(settings.forwardHalfAngle)) then
			local offSince = run.offSince or run.at
			if now - offSince >= settings.offGrace then
				return standing(x, z, now)
			end
			local off = table.clone(run)
			off.x, off.z, off.at, off.offSince = x, z, now, offSince
			return table.freeze(off)
		end
		return table.freeze({
			x = x,
			z = z,
			at = now,
			since = run.since or run.at,
			movedAt = now,
			distance = run.distance + moved,
		})
	end
	local movedAt = run.movedAt
	if not movedAt or now - movedAt > settings.stopGrace then
		return standing(x, z, now)
	end
	return table.freeze({ x = x, z = z, at = now, since = run.since, movedAt = movedAt, distance = run.distance })
end

-- Has it run forwards for runTime and minDistance, and is it still doing so? Time standing at the end does not count.
function DashRules.hasRun(run: Run?, now: number, runTime: number, minDistance: number, settings: Settings): boolean
	if not run then
		return false
	end
	local since, movedAt = run.since, run.movedAt
	return since ~= nil
		and movedAt ~= nil
		and run.offSince == nil
		and now - movedAt <= settings.stopGrace
		and movedAt - since >= runTime
		and run.distance >= minDistance
end

-- Seconds until the next dash swing; 0 when it is ready. dashedAt is when the last one started.
function DashRules.cooldownLeft(dashedAt: number?, now: number, cooldown: number): number
	return if dashedAt then math.max(0, dashedAt + cooldown - now) else 0
end

-- What the screen says, or nil for nothing. ready is whether a click now would dash.
function DashRules.label(left: number, ready: boolean): string?
	if left > 0 then
		return string.format("Dash swing %.1f", math.ceil(left * 10) / 10)
	end
	return if ready then "Dash swing ready" else nil
end

return DashRules
