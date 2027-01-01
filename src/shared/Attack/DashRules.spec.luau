--!strict
local Config = require("../Config/Attack")
local DashRules = require("./DashRules")

local dash = Config.dash
local SETTINGS = { minSpeed = 8, maxSpeed = 80, stopGrace = 0.3, forwardHalfAngle = 30, offGrace = 0.2 }

-- Samples every 0.1 s for seconds, going at speed, angle degrees away from the facing along x. Returns the run and the
-- time it ends.
local function go(
	run: DashRules.Run?,
	from: number,
	seconds: number,
	speed: number,
	angle: number?,
	keys: boolean?
): (DashRules.Run, number)
	local x, z = 0, 0
	if run then
		x, z = run.x, run.z
	end
	local radians = math.rad(angle or 0)
	local latest = run or DashRules.sample(nil, x, z, from, SETTINGS, 1, 0)
	for index = 1, math.floor(seconds * 10 + 0.5) do
		x += math.cos(radians) * speed / 10
		z += math.sin(radians) * speed / 10
		latest = DashRules.sample(latest, x, z, from + index / 10, SETTINGS, 1, 0, keys)
	end
	return latest, from + seconds
end

local function ran(run: DashRules.Run?, now: number): boolean
	return DashRules.hasRun(run, now, 2, 20, SETTINGS)
end

return {
	["two seconds of running is enough, a little less is not"] = function()
		local short, at = go(nil, 0, 1.9, 16)
		assert(not ran(short, at), "1.9 s was enough")
		local long, later = go(short, at, 0.2, 16)
		assert(ran(long, later), "2.1 s was not enough")
	end,
	["walking slower than minSpeed is not a run"] = function()
		local run, at = go(nil, 0, 5, 5)
		assert(not ran(run, at), "a slow walk counted")
	end,
	["a short stop keeps the run, a longer one ends it"] = function()
		local run, at = go(nil, 0, 1.5, 16)
		local paused, resumed = go(run, at, 0.2, 0)
		local carried, now = go(paused, resumed, 0.5, 16)
		assert(ran(carried, now), "a short stop ended the run")
		local stopped, after = go(run, at, 0.6, 0)
		local again, last = go(stopped, after, 0.5, 16)
		assert(not ran(again, last), "a long stop kept the run")
	end,
	["standing still after a run loses it, and does not count as running"] = function()
		local run, at = go(nil, 0, 2.5, 16)
		local stopped, now = go(run, at, 0.5, 0)
		assert(not ran(stopped, now), "still ready after stopping")
		local brief, soon = go(nil, 0, 1.8, 16)
		local waited, later = go(brief, soon, 0.3, 0)
		assert(not ran(waited, later), "standing still finished the run")
	end,
	["a teleport starts over"] = function()
		local run, at = go(nil, 0, 1.9, 16)
		local moved = DashRules.sample(run, run.x + 500, 0, at + 0.1, SETTINGS, 1, 0)
		assert(moved.since == nil and moved.distance == 0, "the jump counted")
	end,
	["the distance has to be covered too"] = function()
		local run, at = go(nil, 0, 2.5, 9)
		assert(ran(run, at), "22 studs was not enough")
		assert(not DashRules.hasRun(run, at, 2, 40, SETTINGS), "22 studs counted as 40")
	end,
	["running backwards, sideways or diagonally never readies it"] = function()
		for _, angle in { 180, 90, -90, 45, -45 } do
			local run, at = go(nil, 0, 5, 16, angle)
			assert(not ran(run, at), `{angle} degrees counted`)
		end
		local run, at = go(nil, 0, 2.5, 16, 20)
		assert(ran(run, at), "nearly straight ahead did not count")
	end,
	["without the forward key it does not count, whatever the movement"] = function()
		local run, at = go(nil, 0, 5, 16, 0, false)
		assert(not ran(run, at), "counted without the key")
	end,
	["turning away from forwards stops readiness at once and ends the run soon"] = function()
		local run, at = go(nil, 0, 2.5, 16)
		local flicked, now = go(run, at, 0.1, 16, 90)
		assert(not ran(flicked, now), "ready while going sideways")
		local back, later = go(flicked, now, 0.1, 16)
		assert(ran(back, later), "one flick of the camera ended the run")
		local backed, after = go(run, at, 0.3, 16, 180)
		local again, last = go(backed, after, 0.5, 16)
		assert(not ran(again, last), "backing off kept the run")
	end,
	["the config's run forwards works for both sides"] = function()
		local run = DashRules.sample(nil, 0, 0, 0, dash, 1, 0)
		for index = 1, math.floor((dash.runTime + 0.1) * 10 + 0.5) do
			run = DashRules.sample(run, index * 1.6, 0, index / 10, dash, 1, 0)
		end
		assert(DashRules.hasRun(run, dash.runTime + 0.1, dash.runTime, dash.minDistance, dash), "running cannot dash")
		assert(dash.forwardHalfAngle > 45, "diagonals do not count")
		assert(dash.forwardHalfAngle + dash.angleSlack < 90, "strafing counts")
		assert(dash.runSlack < dash.runTime and dash.distanceSlack < dash.minDistance, "the server asks nothing")
	end,
	["with the config, a forward diagonal readies it, sideways and backwards do not"] = function()
		for _, case in { { 45, true }, { -45, true }, { 90, false }, { -90, false }, { 135, false }, { 180, false } } do
			local angle, expected = math.rad(case[1] :: number), case[2] :: boolean
			local run = DashRules.sample(nil, 0, 0, 0, dash, 1, 0)
			local x, z = 0, 0
			for index = 1, math.floor((dash.runTime + 0.1) * 10 + 0.5) do
				x += math.cos(angle) * 1.6
				z += math.sin(angle) * 1.6
				run = DashRules.sample(run, x, z, index / 10, dash, 1, 0)
			end
			local ready = DashRules.hasRun(run, dash.runTime + 0.1, dash.runTime, dash.minDistance, dash)
			assert(ready == expected, `{case[1]} degrees`)
		end
	end,
	["pressing left or right during a run keeps it"] = function()
		local run = DashRules.sample(nil, 0, 0, 0, dash, 1, 0)
		local x, z = 0, 0
		for index = 1, math.floor((dash.runTime + 0.1) * 10 + 0.5) do
			local angle = math.rad(if index % 4 < 2 then 45 else 0)
			x += math.cos(angle) * 1.6
			z += math.sin(angle) * 1.6
			run = DashRules.sample(run, x, z, index / 10, dash, 1, 0, true)
		end
		assert(DashRules.hasRun(run, dash.runTime + 0.1, dash.runTime, dash.minDistance, dash), "the run was reset")
	end,
	["the cooldown counts down from the start of the dash"] = function()
		assert(DashRules.cooldownLeft(nil, 10, 6) == 0, "never dashed")
		assert(DashRules.cooldownLeft(10, 12, 6) == 4, "wrong time left")
		assert(DashRules.cooldownLeft(10, 30, 6) == 0, "negative time left")
	end,
	["the screen shows the countdown, then readiness"] = function()
		assert(DashRules.label(2.34, false) == "Dash swing 2.4", "countdown")
		assert(DashRules.label(0, true) == "Dash swing ready", "ready")
		assert(DashRules.label(0, false) == nil, "nothing to say")
	end,
}
