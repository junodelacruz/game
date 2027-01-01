--!strict
-- An enemy's guard: whether it raises it against a swing, and what the guard does to the blow. What breaks it is the
-- stagger meter; see Combat/StaggerMeter. Plain values only, with the time passed in. A state is never edited.

local EnemyGuard = {}

export type Rules = {
	parryChance: number, -- of the swings it sees coming
	blockChance: number,
	reaction: number, -- from seeing a swing until the guard is up
	holdTime: number,
	cooldown: number, -- from the guard coming down until it can go up again
	parryWindow: number, -- a blow this soon after the guard is up is parried, if that was meant
	halfAngle: number, -- each side of the facing
	range: number, -- it minds swings made this close
	restAfterSwing: number, -- no guard this long after its own swing: the player's turn
	breakCooldown: number, -- from the break until the guard can go up again
}

export type State = {
	from: number?, -- the guard is up from here
	to: number?, -- until here
	parry: boolean, -- the next blow in the window is parried
	parryFrom: number?, -- where that window starts
	stance: boolean?, -- it is held while the enemy waits for a move, not raised against a swing
	brokenUntil: number?, -- a blocked blow filled the stagger meter: no guard and no dodge until then
	readyAt: number, -- it cannot go up before
}
export type Outcome = "parry" | "block" | "break"
export type Random = () -> number

function EnemyGuard.new(): State
	return table.freeze({ parry = false, readyAt = 0 })
end

function EnemyGuard.isUp(state: State, now: number): boolean
	local from, to = state.from, state.to
	return from ~= nil and to ~= nil and now >= from and now < to
end

-- Up, or about to be
function EnemyGuard.isBusy(state: State, now: number): boolean
	return state.to ~= nil and now < state.to
end

-- A swing is coming. Perhaps it raises its guard, meaning to parry or only to block. freeAt is when it can start to,
-- which is later than now while it still flinches.
function EnemyGuard.react(state: State, now: number, freeAt: number, rules: Rules, random: Random): State
	local from = math.max(now + rules.reaction, freeAt)
	if EnemyGuard.isBusy(state, now) or from < state.readyAt then
		return state
	end
	local roll = random()
	if roll >= rules.parryChance + rules.blockChance then
		return state
	end
	local after = table.clone(state)
	after.from, after.to = from, from + rules.holdTime
	after.parry, after.parryFrom, after.stance = roll < rules.parryChance, from, nil
	after.readyAt = from + rules.holdTime + rules.cooldown
	return table.freeze(after)
end

function EnemyGuard.isBroken(state: State, now: number): boolean
	return state.brokenUntil ~= nil and now < state.brokenUntil
end

-- Another swing is coming while it is up: it stays up long enough to meet that one too
function EnemyGuard.keepUp(state: State, now: number, rules: Rules): State
	local untilTime = now + rules.reaction + rules.holdTime
	if not EnemyGuard.isBusy(state, now) or untilTime <= (state.to :: number) then
		return state
	end
	local after = table.clone(state)
	after.to, after.readyAt = untilTime, untilTime + rules.cooldown
	return table.freeze(after)
end

-- Raised to wait behind until the given time. Not while it is up already or cooling down.
function EnemyGuard.hold(state: State, now: number, untilTime: number, rules: Rules): State
	local from = now + rules.reaction
	if EnemyGuard.isBusy(state, now) or from < state.readyAt or untilTime <= from then
		return state
	end
	local after = table.clone(state)
	after.from, after.to = from, untilTime
	after.parry, after.parryFrom, after.stance = false, nil, true
	after.readyAt = untilTime + rules.cooldown
	return table.freeze(after)
end

-- A swing at its stance: perhaps it means to parry this one, from after its reaction
function EnemyGuard.readyParry(state: State, now: number, chance: number, rules: Rules, random: Random): State
	if not state.stance or not EnemyGuard.isBusy(state, now) or random() >= chance then
		return state
	end
	local after = table.clone(state)
	after.parry, after.parryFrom = true, now + rules.reaction
	return table.freeze(after)
end

-- A stance comes down at the given time, if it is not down sooner. Another guard is left alone.
function EnemyGuard.release(state: State, now: number, at: number, rules: Rules): State
	if not state.stance or not EnemyGuard.isBusy(state, now) or at >= (state.to :: number) then
		return state
	elseif at <= now then
		return EnemyGuard.lower(state, now, rules)
	end
	local after = table.clone(state)
	after.to, after.readyAt = at, at + rules.cooldown
	return table.freeze(after)
end

-- The guard comes down, or never goes up
function EnemyGuard.lower(state: State, now: number, rules: Rules): State
	if not EnemyGuard.isBusy(state, now) then
		return state
	end
	local after = table.clone(state)
	after.from, after.to, after.parry, after.stance = nil, nil, false, nil
	after.readyAt = now + rules.cooldown
	return table.freeze(after)
end

-- Is the attacker, dx and dz from the enemy, in front of its guard?
function EnemyGuard.covers(facingX: number, facingZ: number, dx: number, dz: number, rules: Rules): boolean
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance == 0 then
		return true
	end
	return (facingX * dx + facingZ * dz) / distance >= math.cos(math.rad(rules.halfAngle)) - 1e-9
end

-- A blow reaches it from the front. nil if the guard is not up, so it goes through
function EnemyGuard.meet(state: State, now: number, rules: Rules): (State, Outcome?)
	if not EnemyGuard.isUp(state, now) then
		return state, nil
	end
	local since = now - (state.parryFrom or state.from :: number)
	if state.parry and since >= 0 and since <= rules.parryWindow then
		return EnemyGuard.lower(state, now, rules), "parry"
	end
	local after = table.clone(state)
	after.parry = false
	return table.freeze(after), "block"
end

-- A blocked blow has filled the stagger meter: the guard is down, and stays down for a while
function EnemyGuard.broken(state: State, now: number, rules: Rules): State
	local after = table.clone(state)
	after.from, after.to, after.parry, after.stance = nil, nil, false, nil
	after.readyAt = now + rules.breakCooldown
	after.brokenUntil = after.readyAt
	return table.freeze(after)
end

return EnemyGuard
