--!strict
-- When the start and stop transitions of a clicked run play, and how fast the character moves during them (issue #65).
-- Takes plain values, so it runs under Lune as well as Roblox.

local TransitionLogic = {}

export type Phase = "idle" | "starting" | "running" | "stopping"
export type State = { phase: Phase, startedAt: number }

-- "start" and "stop" play that clip, "run" hands the start clip over to the run, "cancel" ends whatever clip plays
export type Event = "start" | "run" | "stop" | "cancel"

export type Input = {
	allowed: boolean, -- transitions may happen at all
	remaining: number?, -- studs left to the destination, or nil with no walk
	moving: boolean, -- already running over the ground
	held: boolean, -- the destination can still move, so do not brake for it
	now: number,
}

export type Settings = {
	minDistance: number,
	startSpeed: number,
	startTime: number,
	startClipTime: number,
	stopDistance: number,
	stopSpeed: number,
	stopShort: number,
}

TransitionLogic.initial = { phase = "idle", startedAt = 0 } :: State

local IDLE = TransitionLogic.initial

-- Returns the new state, the share of the normal speed to move at, and what happened
function TransitionLogic.step(state: State, input: Input, settings: Settings): (State, number, Event?)
	local remaining = input.remaining
	if not input.allowed or remaining == nil then
		return IDLE, 1, "cancel"
	end

	local phase = state.phase
	local braking = remaining <= settings.stopDistance and not input.held
	-- Constant deceleration: the speed goes with the square root of the distance left
	local left = math.max(remaining - settings.stopShort, 0) / (settings.stopDistance - settings.stopShort)
	local brakeSpeed = math.clamp(math.sqrt(left), settings.stopSpeed, 1)

	if phase == "idle" then
		-- The stop clip may still be playing its end, so moving again cuts it off
		if input.moving then
			local next: State = if remaining > settings.stopDistance
				then { phase = "running", startedAt = input.now }
				else IDLE
			return next, 1, "cancel"
		end
		if remaining >= settings.minDistance then
			return { phase = "starting", startedAt = input.now }, settings.startSpeed, "start"
		end
		return state, 1, nil
	end

	if phase == "stopping" then
		if not braking then
			return { phase = "running", startedAt = input.now }, 1, "cancel"
		end
		-- It has stopped: leave the clip to finish standing up. The speed stays low until then, or it would lurch
		if not input.moving then
			return IDLE, 1, nil
		end
		return state, brakeSpeed, nil
	end

	if braking then
		return { phase = "stopping", startedAt = input.now }, brakeSpeed, "stop"
	end

	if phase == "starting" then
		local elapsed = input.now - state.startedAt
		if elapsed >= settings.startClipTime then
			return { phase = "running", startedAt = input.now }, 1, "run"
		end
		local share = math.clamp(elapsed / settings.startTime, 0, 1)
		return state, settings.startSpeed + (1 - settings.startSpeed) * share, nil
	end

	return state, 1, nil
end

return TransitionLogic
