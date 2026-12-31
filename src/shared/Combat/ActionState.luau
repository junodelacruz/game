--!strict
-- What one character is doing in combat, what may interrupt it, and the button press waiting its turn. Plain values
-- only, with the time passed in: no services, instances or remotes, so it can also run in a server simulation.
-- A state is never edited. A change makes a new one, and nothing changing returns the same table.

local ActionState = {}

export type Action = "attack" | "dodge" | "guard" -- what a button asks for
export type Interrupt = Action | "move"
export type Phase = "idle" | "windup" | "strike" | "recovery" | "charge" | "roll" | "guard" | "stagger"
-- What became of a press the caller tried: it started, it may still later, or it never will
export type Verdict = "start" | "wait" | "drop"

export type Cancels = { [Phase]: { [Interrupt]: boolean } }
export type Buffer = { [Action]: number } -- seconds a press is remembered
export type Hit = { duration: number, hitTime: number, chainAt: number?, recoverAt: number? }

export type Current = {
	kind: "attack" | "charge" | "roll" | "guard" | "stagger",
	startedAt: number,
	endsAt: number,
	-- Attacks only
	strikeAt: number?,
	recoverAt: number?,
	chains: boolean?, -- another attack can follow before it ends
}

export type State = {
	current: Current?,
	press: { action: Action, at: number }?,
}

function ActionState.new(): State
	return table.freeze({})
end

local function with(current: Current?, press: { action: Action, at: number }?): State
	return table.freeze({ current = current, press = press })
end

function ActionState.phase(state: State, now: number): Phase
	local current = state.current
	if not current or now >= current.endsAt then
		return "idle"
	end
	if current.kind ~= "attack" then
		return current.kind :: Phase
	end
	if current.recoverAt and now >= current.recoverAt then
		return "recovery"
	end
	if current.strikeAt and now >= current.strikeAt then
		return "strike"
	end
	return "windup"
end

function ActionState.isAttacking(state: State, now: number): boolean
	local phase = ActionState.phase(state, now)
	return phase == "windup" or phase == "strike" or phase == "recovery" or phase == "charge"
end

-- In the middle of something, so not free to do what needs both hands, such as talking
function ActionState.isBusy(state: State, now: number): boolean
	return ActionState.phase(state, now) ~= "idle"
end

function ActionState.allows(state: State, interrupt: Interrupt, now: number, cancels: Cancels): boolean
	return cancels[ActionState.phase(state, now)][interrupt] == true
end

function ActionState.startAttack(state: State, hit: Hit, now: number): State
	return with({
		kind = "attack",
		startedAt = now,
		strikeAt = now + hit.hitTime,
		recoverAt = now + (hit.chainAt or hit.recoverAt or hit.duration),
		endsAt = now + hit.duration,
		chains = hit.chainAt ~= nil,
	}, state.press)
end

-- Charging has no end of its own; letting go starts the slash. A click during it is not kept.
function ActionState.startCharge(state: State, now: number): State
	return with({ kind = "charge", startedAt = now, endsAt = math.huge, chains = false }, state.press)
end

function ActionState.startRoll(state: State, duration: number, now: number): State
	return with({ kind = "roll", startedAt = now, endsAt = now + duration }, state.press)
end

function ActionState.startStagger(state: State, duration: number, now: number): State
	local endsAt = now + duration
	local current = state.current
	-- One stagger never cuts another short
	if current and current.kind == "stagger" then
		endsAt = math.max(endsAt, current.endsAt)
	end
	return with({ kind = "stagger", startedAt = now, endsAt = endsAt }, state.press)
end

-- Guarding has no end of its own; finish lowers it
function ActionState.startGuard(state: State, now: number): State
	return with({ kind = "guard", startedAt = now, endsAt = math.huge }, state.press)
end

-- Ends the action that started at startedAt. A later one is left alone, so a late cleanup cannot end it.
function ActionState.finish(state: State, startedAt: number): State
	local current = state.current
	if not current or current.startedAt ~= startedAt then
		return state
	end
	return with(nil, state.press)
end

-- Remembers a press, in place of any older one. Nothing chains from a finisher, so a click during one is not kept:
-- it would start a new combo long after it was made.
function ActionState.press(state: State, action: Action, now: number): State
	local current = state.current
	if action == "attack" and current and current.chains == false and now < current.endsAt then
		return state
	end
	return with(state.current, table.freeze({ action = action, at = now }))
end

function ActionState.forget(state: State): State
	if not state.press then
		return state
	end
	return with(state.current, nil)
end

-- The press that is still waiting, if it has not expired
function ActionState.pending(state: State, now: number, buffer: Buffer): Action?
	local press = state.press
	if press and now - press.at <= buffer[press.action] then
		return press.action
	end
	return nil
end

-- The action to try now: a waiting press that may interrupt what is going on
function ActionState.ready(state: State, now: number, cancels: Cancels, buffer: Buffer): Action?
	local action = ActionState.pending(state, now, buffer)
	if action and ActionState.allows(state, action, now, cancels) then
		return action
	end
	return nil
end

-- After trying the press: only one that may still start later is kept
function ActionState.resolve(state: State, verdict: Verdict): State
	if verdict == "wait" then
		return state
	end
	return ActionState.forget(state)
end

return ActionState
