--!strict
-- How much longer a guard can be held. Holding drains it, blocked blows drain it more, a parry gives some back and it
-- refills while the guard is down. Empty, the guard breaks: a stagger, then a while before it can go up again. Plain
-- values only, with the time passed in. A state is never edited.

local GuardMeter = {}

export type Settings = {
	max: number,
	holdDrain: number, -- per second while guarding
	blockCost: number, -- per point of damage a blocked blow would have done
	parryRestore: number,
	regen: number, -- per second while not guarding
	regenDelay: number, -- after the guard comes down or takes a blow
	breakStagger: number, -- seconds helpless after a break
	breakCooldown: number, -- seconds from the break until the guard can go up again
}

export type State = {
	value: number,
	at: number, -- the time value is of
	guarding: boolean,
	restAt: number, -- refilling starts here
	brokenAt: number?, -- the latest break
}

function GuardMeter.new(now: number, settings: Settings): State
	return table.freeze({ value = settings.max, at = now, guarding = false, restAt = now })
end

local function broken(at: number, settings: Settings): State
	return table.freeze({ value = 0, at = at, guarding = false, restAt = at + settings.regenDelay, brokenAt = at })
end

-- The state at now. An earlier now, from a press that took a while to arrive, changes nothing.
function GuardMeter.advance(state: State, now: number, settings: Settings): State
	if now <= state.at then
		return state
	end
	local value = state.value
	if state.guarding then
		value -= settings.holdDrain * (now - state.at)
		if value <= 0 then
			return broken(state.at + state.value / settings.holdDrain, settings)
		end
	else
		local resting = now - math.max(state.at, state.restAt)
		value = math.min(settings.max, value + settings.regen * math.max(0, resting))
	end
	local after = table.clone(state)
	after.value, after.at = value, now
	return table.freeze(after)
end

-- May the guard be up at now?
function GuardMeter.canGuard(state: State, now: number, settings: Settings): boolean
	local brokenAt = state.brokenAt
	return brokenAt == nil or now >= brokenAt + settings.breakCooldown
end

function GuardMeter.isStaggered(state: State, now: number, settings: Settings): boolean
	local brokenAt = state.brokenAt
	return brokenAt ~= nil and now < brokenAt + settings.breakStagger
end

function GuardMeter.setGuarding(state: State, guarding: boolean, at: number, settings: Settings): State
	local current = GuardMeter.advance(state, at, settings)
	if current.guarding == guarding or (guarding and not GuardMeter.canGuard(current, at, settings)) then
		return current
	end
	local after = table.clone(current)
	after.guarding = guarding
	if not guarding then
		after.restAt = math.max(after.restAt, current.at + settings.regenDelay)
	end
	return table.freeze(after)
end

-- A blow of damage was blocked. The blow that empties the meter is still blocked, and breaks the guard.
function GuardMeter.blocked(state: State, damage: number, now: number, settings: Settings): State
	local current = GuardMeter.advance(state, now, settings)
	local value = current.value - damage * settings.blockCost
	if value <= 0 then
		-- Unless holding it had broken it already
		return if current.brokenAt and not GuardMeter.canGuard(current, now, settings)
			then current
			else broken(current.at, settings)
	end
	local after = table.clone(current)
	after.value, after.restAt = value, current.at + settings.regenDelay
	return table.freeze(after)
end

function GuardMeter.parried(state: State, now: number, settings: Settings): State
	local current = GuardMeter.advance(state, now, settings)
	if not GuardMeter.canGuard(current, now, settings) then
		return current
	end
	local after = table.clone(current)
	after.value = math.min(settings.max, current.value + settings.parryRestore)
	return table.freeze(after)
end

return GuardMeter
