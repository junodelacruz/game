--!strict
local MomentumLogic = require("./MomentumLogic")

local QUICK = { startSpeed = 0.45, startTime = 0.25, stopTime = 0.2 }
local LONG = { startSpeed = 0.2, startTime = 0.6, stopTime = 0.6 }
local FRAME = 1 / 60

type State = MomentumLogic.State

local function step(state: State, x: number, z: number, forward: boolean): (State, MomentumLogic.Event?)
	return MomentumLogic.step(state, x, z, forward, FRAME, QUICK, LONG)
end

local function run(state: State, x: number, z: number, forward: boolean, seconds: number): (State, { string })
	local events = {}
	for _ = 1, math.round(seconds / FRAME) do
		local event
		state, event = step(state, x, z, forward)
		if event then
			table.insert(events, event)
		end
	end
	return state, events
end

local function glide(state: State): number
	local distance = 0
	while state.share > 0 do
		state = step(state, 0, 0, false)
		distance += state.share * 20 * FRAME
	end
	return distance
end

local function assertNear(actual: number, expected: number)
	assert(math.abs(actual - expected) < 1e-6, `got {actual}, expected {expected}`)
end

local function assertEvents(events: { string }, expected: string)
	local actual = table.concat(events, " ")
	assert(actual == expected, `got "{actual}", expected "{expected}"`)
end

return {
	["sideways moves on the first frame and reaches full speed quickly, with no clip"] = function()
		local state, event = step(MomentumLogic.still, 1, 0, false)
		assertNear(state.share, 0.45)
		assert(event == "cancel", "ends a stop clip still standing up")
		assertNear(run(MomentumLogic.still, 1, 0, false, 0.25 + FRAME).share, 1)
		assertNear(run(MomentumLogic.still, 1, 0, false, 2).share, 1)
	end,
	["forward from standing takes the long start, then hands over to the run"] = function()
		assertNear((step(MomentumLogic.still, 0, -1, true)).share, 0.2)
		local state, events = run(MomentumLogic.still, 0, -1, true, 0.5)
		assert(state.share < 1 and state.phase == "starting", "still speeding up")
		assertEvents(events, "start")
		state, events = run(MomentumLogic.still, 0, -1, true, 2)
		assertNear(state.share, 1)
		assertEvents(events, "start run")
	end,
	["a forward stop glides about six studs at 20 studs a second, another about two"] = function()
		local forward = run(MomentumLogic.still, 0, -1, true, 1)
		local sideways = run(MomentumLogic.still, 1, 0, false, 1)
		local long, short = glide(forward), glide(sideways)
		assert(long > 5.7 and long < 6.1, `glided {long}`)
		assert(short > 1.7 and short < 2.1, `glided {short}`)
		local state, events = run(forward, 0, 0, false, 2)
		assertEvents(events, "stop")
		assert(state.phase == "still", "halted")
	end,
	["a short tap forward stops from the speed it reached"] = function()
		local tapped = run(MomentumLogic.still, 0, -1, true, 0.1)
		local state, event = step(tapped, 0, 0, false)
		assert(event == "stop" and state.share < 0.4, "brakes at once")
		assert(glide(tapped) < 1, "a small step")
	end,
	["turning off forward during the long start ends it"] = function()
		local starting = run(MomentumLogic.still, 0, -1, true, 0.1)
		local state, event = step(starting, 1, 0, false)
		assert(event == "cancel" and state.phase == "running", "quick from here")
		assertNear(state.share, 0.45)
	end,
	["a key pressed during the glide speeds up from there, in the new direction"] = function()
		local gliding = run(run(MomentumLogic.still, 0, -1, true, 1), 0, 0, false, 0.2)
		local state, event = step(gliding, 0, 1, false)
		assert(state.share > gliding.share, "speeds up")
		assert(event == "cancel", "ends the stop clip")
		assertNear(state.z, 1)
		state, event = step(gliding, 0, -1, true)
		assert(event == "cancel" and state.phase == "running", "no start clip from a run")
	end,
	["changing direction at full speed keeps it, with no clip"] = function()
		local state, event = step(run(MomentumLogic.still, 1, 0, false, 1), 0, -1, true)
		assertNear(state.share, 1)
		assert(event == nil, "already running")
	end,
	["a key held through an attack moves off quickly, without the long start"] = function()
		local state, event = step(MomentumLogic.held(0, -1, 0), 0, -1, true)
		assertNear(state.share, 0.45)
		assert(event == nil, "no start clip")
		assert(MomentumLogic.held(0, 0, 1).phase == "still", "nothing held")
	end,
	["carries the speed it already had"] = function()
		local state = MomentumLogic.carry(0, -10, 20)
		assertNear(state.share, 0.5)
		assertNear(state.z, -1)
		assertNear(MomentumLogic.carry(40, 0, 20).share, 1)
		assertNear(MomentumLogic.carry(0, 0, 20).share, 0)
	end,
}
