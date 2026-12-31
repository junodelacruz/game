--!strict
local Config = require("../Config/Attack")
local DashRules = require("./DashRules")

local dash = Config.dash
local SETTINGS = { minSpeed = 8, maxSpeed = 80, stopGrace = 0.3 }

-- Samples every 0.1 s for seconds, going along x at speed. Returns the run and the time it ends.
local function go(run: DashRules.Run?, from: number, seconds: number, speed: number): (DashRules.Run, number)
	local x = if run then run.x else 0
	local latest = run or DashRules.sample(nil, x, 0, from, SETTINGS)
	for index = 1, math.floor(seconds * 10 + 0.5) do
		x += speed / 10
		latest = DashRules.sample(latest, x, 0, from + index / 10, SETTINGS)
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
		local moved = DashRules.sample(run, run.x + 500, 0, at + 0.1, SETTINGS)
		assert(moved.since == nil and moved.distance == 0, "the jump counted")
	end,
	["the distance has to be covered too"] = function()
		local run, at = go(nil, 0, 2.5, 9)
		assert(ran(run, at), "22 studs was not enough")
		assert(not DashRules.hasRun(run, at, 2, 40, SETTINGS), "22 studs counted as 40")
	end,
	["the config's run is long enough for both sides"] = function()
		-- Backing away is the slowest run, 0.7 of the WalkSpeed of 16
		local run, at = go(nil, 0, dash.runTime + 0.1, 16 * 0.7)
		assert(DashRules.hasRun(run, at, dash.runTime, dash.minDistance, dash), "backing away cannot dash")
		assert(dash.runSlack < dash.runTime and dash.distanceSlack < dash.minDistance, "the server asks nothing")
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
