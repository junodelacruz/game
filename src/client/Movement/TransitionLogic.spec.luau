local TransitionLogic = require("./TransitionLogic")

local SETTINGS = {
	minDistance = 5,
	startSpeed = 0.5,
	startTime = 0.2,
	startClipTime = 0.3,
	stopDistance = 3,
	stopSpeed = 0.2,
	stopShort = 1,
	stopTime = 0.6,
}

local function input(overrides)
	local value = { allowed = true, remaining = 20, moving = true, held = false, now = 0 }
	for key, new in overrides do
		value[key] = new
	end
	return value
end

local function step(phase, overrides)
	return TransitionLogic.step({ phase = phase, startedAt = 0, share = 1 }, input(overrides), SETTINGS)
end

local function close(a, b)
	assert(math.abs(a - b) < 1e-6, `{a} is not {b}`)
end

local tests = {}

tests["a walk from standing starts at the start speed"] = function()
	local state, speed, event = step("idle", { moving = false })
	assert(state.phase == "starting" and event == "start", "state.phase == 'starting' and event == 'start'")
	close(speed, 0.5)
end

tests["a short walk has no transitions"] = function()
	local state, speed, event = step("idle", { moving = false, remaining = 4 })
	assert(
		state.phase == "idle" and event == nil and speed == 1,
		"state.phase == 'idle' and event == nil and speed == 1"
	)
end

tests["a new destination while already running does not replay the start"] = function()
	local state, speed, event = step("idle", {})
	assert(
		state.phase == "running" and event == "cancel" and speed == 1,
		"state.phase == 'running' and event == 'cancel' and speed == 1"
	)
	state, speed, event = step("running", { remaining = 40 })
	assert(
		state.phase == "running" and event == nil and speed == 1,
		"state.phase == 'running' and event == nil and speed == 1"
	)
end

tests["the speed ramps up and then the run takes over"] = function()
	local state, speed, event = step("starting", { now = 0.1 })
	assert(state.phase == "starting" and event == nil, "state.phase == 'starting' and event == nil")
	close(speed, 0.75)
	state, speed = step("starting", { now = 0.25 })
	assert(state.phase == "starting", "state.phase == 'starting'")
	close(speed, 1)
	state, speed, event = step("starting", { now = 0.3 })
	assert(
		state.phase == "running" and event == "run" and speed == 1,
		"state.phase == 'running' and event == 'run' and speed == 1"
	)
end

tests["it brakes near the destination"] = function()
	local state, speed, event = step("running", { remaining = 3 })
	assert(state.phase == "stopping" and event == "stop", "starts stopping")
	close(speed, 1)
	state, speed, event = step("stopping", { remaining = 1.5 })
	assert(state.phase == "stopping" and event == nil, "keeps stopping")
	close(speed, 0.5)
	local _, slowest = step("stopping", { remaining = 0.2 })
	close(slowest, 0.2)
end

tests["a short walk brakes late, from the speed it reached"] = function()
	-- At 0.1 s the speed is 0.75, which needs 0.75^2 of the 2 studs, and the 1 it halts short
	local state, speed, event = step("starting", { now = 0.1, remaining = 2.5 })
	assert(state.phase == "starting" and event == nil, "still speeding up")
	state, speed, event = step("starting", { now = 0.1, remaining = 2.1 })
	assert(state.phase == "stopping" and event == "stop", "brakes")
	assert(speed <= 0.75, "never speeds up to brake")
	close(state.share, 0.75)
	close(TransitionLogic.stopClipStart(state.share, SETTINGS), 0.15)
	close(TransitionLogic.stopClipStart(1, SETTINGS), 0)
end

tests["stopping leaves the stop clip playing"] = function()
	local state, speed, event = step("stopping", { remaining = 1, moving = false })
	assert(state.phase == "idle" and event == nil and speed == 1, "done once it stands")
end

tests["a held destination is not braked for"] = function()
	local state, speed, event = step("running", { remaining = 2, held = true })
	assert(
		state.phase == "running" and event == nil and speed == 1,
		"state.phase == 'running' and event == nil and speed == 1"
	)
end

tests["a farther destination cancels the stop"] = function()
	local state, speed, event = step("stopping", { remaining = 30 })
	assert(
		state.phase == "running" and event == "cancel" and speed == 1,
		"state.phase == 'running' and event == 'cancel' and speed == 1"
	)
end

tests["combat, a drawn sword or a cancelled walk ends it at once"] = function()
	for _, overrides in { { allowed = false }, { remaining = false } } do
		local given = input(overrides)
		if given.remaining == false then
			given.remaining = nil
		end
		local state, speed, event =
			TransitionLogic.step({ phase = "starting", startedAt = 0, share = 1 }, given, SETTINGS)
		assert(
			state.phase == "idle" and event == "cancel" and speed == 1,
			"state.phase == 'idle' and event == 'cancel' and speed == 1"
		)
	end
end

return tests
