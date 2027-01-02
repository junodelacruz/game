--!strict
-- The weight in combat movement: speed builds up when a key is pressed, and the character glides on a little once
-- every key is released. A run straight forward from standing and its stop take longer and have clips. Plain numbers
-- only, so it can be tested without Roblox.

local MomentumLogic = {}

export type Timing = {
	startSpeed: number, -- share of full speed on the first frame
	startTime: number, -- seconds from there to full speed
	stopTime: number, -- seconds from full speed to a halt
}

-- "starting" is only the long start; every other movement is "running"
export type Phase = "still" | "starting" | "running" | "stopping"

-- As in TransitionLogic: "start" and "stop" play that clip, "run" hands the start clip over to the run, "cancel" ends
-- whatever clip plays
export type Event = "start" | "run" | "stop" | "cancel"

export type State = {
	phase: Phase,
	share: number, -- of full speed
	x: number, -- the world direction last moved in, slowed by its own speed share (sideways, backward)
	z: number,
	forward: boolean, -- moving in a way the clips show
}

MomentumLogic.still = table.freeze({ phase = "still", share = 0, x = 0, z = 0, forward = false }) :: State

-- x and z are what the keys ask for, both zero with none held. forward is whether the clips fit that direction.
function MomentumLogic.step(
	state: State,
	x: number,
	z: number,
	forward: boolean,
	deltaTime: number,
	quick: Timing,
	long: Timing
): (State, Event?)
	local phase = state.phase
	if x ~= 0 or z ~= 0 then
		local starting = forward and (phase == "still" or phase == "starting")
		local timing = if starting then long else quick
		-- The frame that starts a move shows startSpeed itself
		local share = if state.share < timing.startSpeed
			then timing.startSpeed
			else math.min(1, state.share + (1 - timing.startSpeed) * deltaTime / timing.startTime)
		local event: Event? = nil
		if starting then
			event = if phase == "still" then "start" elseif share >= 1 then "run" else nil
		elseif phase ~= "running" then
			event = "cancel"
		end
		return {
			phase = if starting and share < 1 then "starting" else "running",
			share = share,
			x = x,
			z = z,
			forward = forward,
		},
			event
	end

	if phase == "still" then
		return state, nil -- the stop clip may still be standing up
	end
	local share = state.share - deltaTime / (if state.forward then long else quick).stopTime
	local stopping = phase == "stopping"
	if share <= 0 then
		return MomentumLogic.still, if stopping then nil else "cancel"
	end
	return { phase = "stopping", share = share, x = state.x, z = state.z, forward = state.forward },
		if stopping then nil elseif state.forward then "stop" else "cancel"
end

-- Something else holds the character. With a key held it moves off again quickly, without the long start.
function MomentumLogic.held(x: number, z: number, share: number): State
	if x == 0 and z == 0 then
		return MomentumLogic.still
	end
	return { phase = "running", share = share, x = x, z = z, forward = false }
end

-- Already moving at this velocity, such as when a fight begins during a run
function MomentumLogic.carry(velocityX: number, velocityZ: number, fullSpeed: number): State
	local speed = math.sqrt(velocityX * velocityX + velocityZ * velocityZ)
	if fullSpeed <= 0 or speed < 1e-3 then
		return MomentumLogic.still
	end
	return MomentumLogic.held(velocityX / speed, velocityZ / speed, math.min(1, speed / fullSpeed))
end

return MomentumLogic
