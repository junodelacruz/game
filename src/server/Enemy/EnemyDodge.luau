--!strict
-- An enemy's dodge: whether it rolls away from a swing, which ways it would go and what the roll does at each moment.
-- Plain values only, with the time passed in. A state is never edited, and nothing changing returns the same table.

local EnemyDodge = {}

export type Rules = {
	chance: number, -- of the swings it sees coming
	range: number, -- it minds swings made this close
	halfAngle: number, -- each side of the facing
	reaction: number, -- from seeing a swing until the roll begins
	duration: number,
	protect: number, -- from the start of the roll no blow reaches it this long
	cooldown: number, -- from the start of one roll to the start of the next
	distance: number,
	backChance: number, -- to try straight back before a side
	startSpeed: number, -- as DodgeRules.speed: the speed at the start as a share of the average
}

export type State = {
	from: number?, -- the roll begins here
	readyAt: number, -- no other before this
	side: number, -- 1 or -1: which side it tries first
	back: boolean, -- it tries straight back before a side
}
export type Way = { x: number, z: number }
export type Random = () -> number

function EnemyDodge.new(): State
	return table.freeze({ readyAt = 0, side = 1, back = false })
end

-- About to roll, or rolling
function EnemyDodge.isBusy(state: State, now: number, rules: Rules): boolean
	return state.from ~= nil and now < state.from + rules.duration
end

function EnemyDodge.isRolling(state: State, now: number, rules: Rules): boolean
	return EnemyDodge.isBusy(state, now, rules) and now >= state.from :: number
end

function EnemyDodge.protects(state: State, now: number, rules: Rules): boolean
	local from = state.from
	return from ~= nil and now >= from and now < from + rules.protect
end

-- A swing is coming. Perhaps it decides to roll: roll is the swing's draw, 0 to 1, which the guard shares, and random
-- picks the way
function EnemyDodge.react(state: State, now: number, rules: Rules, roll: number, random: Random): State
	local from = now + rules.reaction
	if EnemyDodge.isBusy(state, now, rules) or from < state.readyAt or roll >= rules.chance then
		return state
	end
	return table.freeze({
		from = from,
		readyAt = from + rules.cooldown,
		side = if random() < 0.5 then -1 else 1,
		back = random() < rules.backChance,
	})
end

-- A blow got through, or there is nowhere to go: the roll is off. The cooldown stays.
function EnemyDodge.cancel(state: State, now: number, rules: Rules): State
	if not EnemyDodge.isBusy(state, now, rules) then
		return state
	end
	local after = table.clone(state)
	after.from = nil
	return table.freeze(after)
end

-- The ways to try, best first, with the attacker dx and dz away: to a side or back, never toward them
function EnemyDodge.ways(state: State, dx: number, dz: number): { Way }
	local length = math.sqrt(dx * dx + dz * dz)
	if length == 0 then
		return {}
	end
	local x, z = dx / length, dz / length
	local first = { x = -z * state.side, z = x * state.side }
	local second = { x = -first.x, z = -first.z }
	local back = { x = -x, z = -z }
	return if state.back then { back, first, second } else { first, second, back }
end

-- The share of the distance covered by now, 0 to 1: fast at first
function EnemyDodge.share(state: State, now: number, rules: Rules): number
	local from = state.from
	if not from then
		return 0
	end
	local progress = math.clamp((now - from) / rules.duration, 0, 1)
	return rules.startSpeed * progress + (1 - rules.startSpeed) * progress * progress
end

return EnemyDodge
