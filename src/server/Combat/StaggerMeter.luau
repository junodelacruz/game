--!strict
-- The stagger meter (issue #175), for players and enemies. It starts empty, fills from blows taken, blows blocked and
-- blows of one's own that are parried, and drains once it has been left alone. Full, it empties and its owner is
-- stunned. Plain values only, with the time passed in. A state is never edited.
--
-- While the owner is immune (stunned, or just after a stun, see StunRules) it stops just short of full, so that the
-- stun is not lost, only put off to the first blow afterwards, and stuns do not chain.

local StaggerMeter = {}

export type Rules = {
	max: number,
	hitCost: number, -- per point of damage taken
	blockCost: number, -- per point of damage blocked
	parryRelief: number, -- a parry takes this much off
	parriedFill: number, -- added when one's own blow is parried
	chargedFill: number?, -- added by a full charged hit, in place of its damage times hitCost
	drain: number, -- per second
	drainDelay: number, -- after the latest blow
	stunTime: number, -- seconds helpless once it is full
}

export type State = {
	value: number, -- the meter as of at
	at: number,
	restAt: number, -- draining starts here
	brokenAt: number?, -- the latest time the guard broke: a blocked blow filled it
}

function StaggerMeter.new(now: number): State
	return table.freeze({ value = 0, at = now, restAt = now })
end

-- The state at now. An earlier now, from a press that took a while to arrive, changes nothing.
function StaggerMeter.advance(state: State, now: number, rules: Rules): State
	if now <= state.at then
		return state
	end
	local draining = math.max(0, now - math.max(state.at, state.restAt))
	local after = table.clone(state)
	after.value, after.at = math.max(0, state.value - rules.drain * draining), now
	return table.freeze(after)
end

-- Adds amount. True if that filled it.
function StaggerMeter.fill(state: State, amount: number, now: number, immune: boolean, rules: Rules): (State, boolean)
	local current = StaggerMeter.advance(state, now, rules)
	local value = current.value + amount
	local full = value >= rules.max - 1e-9
	if full then
		value = if immune then rules.max - 1 else 0
	end
	local after = table.clone(current)
	after.value, after.restAt = value, current.at + rules.drainDelay
	return table.freeze(after), full and not immune
end

-- A blow of damage got through. True if that filled it.
function StaggerMeter.hit(state: State, damage: number, now: number, immune: boolean, rules: Rules): (State, boolean)
	return StaggerMeter.fill(state, damage * rules.hitCost, now, immune, rules)
end

-- The guard is broken whatever the meter holds, which empties it
function StaggerMeter.broken(state: State, now: number, rules: Rules): State
	local after = table.clone(StaggerMeter.advance(state, now, rules))
	after.value, after.restAt, after.brokenAt = 0, after.at, after.at
	return table.freeze(after)
end

-- A blow of damage was blocked. The blow that fills the meter is still blocked, and breaks the guard: true.
function StaggerMeter.blocked(
	state: State,
	damage: number,
	now: number,
	immune: boolean,
	rules: Rules
): (State, boolean)
	local after, full = StaggerMeter.fill(state, damage * rules.blockCost, now, immune, rules)
	if full then
		return StaggerMeter.broken(after, after.at, rules), true
	end
	return after, false
end

function StaggerMeter.parried(state: State, now: number, rules: Rules): State
	local after = table.clone(StaggerMeter.advance(state, now, rules))
	after.value = math.max(0, after.value - rules.parryRelief)
	return table.freeze(after)
end

-- May the guard be up at now, cooldown seconds after it last broke?
function StaggerMeter.canGuard(state: State, now: number, cooldown: number): boolean
	local brokenAt = state.brokenAt
	return brokenAt == nil or now >= brokenAt + cooldown
end

return StaggerMeter
