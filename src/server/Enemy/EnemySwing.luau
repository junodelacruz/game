--!strict
-- One swing of an enemy: when it may start, where it aims, when it hits and what. Plain values only.
-- A swing is never edited. It turns after its target until its aim locks, shortly before the hit.
local HitShape = require("../Attack/HitShape")

local EnemySwing = {}

-- The parts of a type's data used here; see shared/Enemy/Types
export type Attack = {
	windUp: number,
	recovery: number,
	hit: HitShape.Shape,
	lunge: number,
	flinchable: boolean,
	holdMax: number?, -- in place of the type's
	lockTime: number?, -- in place of the type's
	catchRange: number?, -- with catchTime: it also reaches a player who has just rolled, this far away
	catchTime: number?,
	catchFollow: number?, -- after the blade it still goes after a player it caught rolling
}
export type Rules = {
	startDistance: number,
	holdMax: number,
	pause: { min: number, max: number },
	lockTime: number,
	lungeTime: number,
	strikeTime: number,
	stopDistance: number,
	lead: number?, -- from deciding to swing until the swing starts
	lungeSettle: number?, -- the lunge is over this long before the hit
	followUp: { link: number, windUp: number, holdMax: number, lunge: number },
	counter: Counter?,
}
-- The swing that answers a hit taken right after one of its own: which attack, how fast it winds up, and for how long
-- after a swing a hit brings it and does not flinch it
export type Counter = { attack: number, windUp: number, window: number }
export type Combos = { { number } }

export type Swing = {
	attack: number, -- which of the type's attacks
	combo: { number }, -- the attacks of the combo it is part of
	step: number, -- which of them this is
	startedAt: number,
	hold: number, -- how long the raised pose is held on top of the wind-up
	aimX: number, -- where it faces and hits, one long
	aimZ: number,
	locked: boolean, -- it no longer turns
	landed: boolean, -- the hit moment has passed
	chasing: boolean, -- it is dashing after a player who rolled; see chases
	counter: boolean?, -- it answers a hit; see counter
}

-- random gives a number from 0 up to, not including, 1
export type Random = () -> number

-- Is a target close enough to swing at? Flat, like the hit, and no higher or lower than the hit reaches.
function EnemySwing.isClose(dx: number, dy: number, dz: number, maxHeight: number, rules: Rules): boolean
	return math.abs(dy) <= maxHeight and math.sqrt(dx * dx + dz * dz) <= rules.startDistance
end

local function aim(dx: number, dz: number, x: number, z: number): (number, number)
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > 0 then
		return dx / distance, dz / distance
	end
	return x, z -- a target on the same spot has no direction
end

local function make(combo: { number }, step: number, now: number, hold: number, aimX: number, aimZ: number): Swing
	return table.freeze({
		attack = combo[step],
		combo = combo,
		step = step,
		startedAt = now,
		hold = hold,
		aimX = aimX,
		aimZ = aimZ,
		locked = false,
		landed = false,
		chasing = false,
	})
end

-- The data of the attack this swing makes. A follow-up in a combo winds up faster and lunges less, and a counter
-- winds up in its own time.
function EnemySwing.attackOf<T>(swing: Swing, attacks: { T & Attack }, rules: Rules): T & Attack
	local attack = attacks[swing.attack]
	if swing.counter and rules.counter then
		local counter: any = table.clone(attack :: any)
		counter.windUp = rules.counter.windUp
		return counter
	elseif swing.step == 1 then
		return attack
	end
	local follow: any = table.clone(attack :: any)
	follow.windUp = rules.followUp.windUp
	follow.lunge = math.min(follow.lunge, rules.followUp.lunge)
	return follow
end

-- Picks a combo and a hold for its first swing, and aims at a target that is dx, dz away
function EnemySwing.start(
	combos: Combos,
	dx: number,
	dz: number,
	facingX: number,
	facingZ: number,
	now: number,
	rules: Rules,
	random: Random,
	attacks: { Attack }?
): Swing
	local combo = combos[math.min(#combos, 1 + math.floor(random() * #combos))]
	local aimX, aimZ = aim(dx, dz, facingX, facingZ)
	local own = if attacks then attacks[combo[1]] else nil
	local holdMax = if own and own.holdMax then own.holdMax else rules.holdMax
	return make(combo, 1, now + (rules.lead or 0), random() * holdMax, aimX, aimZ)
end

-- The quick swing that answers a hit: one attack, no hold. Only with rules.counter.
function EnemySwing.counter(dx: number, dz: number, facingX: number, facingZ: number, now: number, rules: Rules): Swing
	local counter = rules.counter :: Counter
	local aimX, aimZ = aim(dx, dz, facingX, facingZ)
	local swing = table.clone(make({ counter.attack }, 1, now + (rules.lead or 0), 0, aimX, aimZ))
	swing.counter = true
	return table.freeze(swing)
end

function EnemySwing.hasNext(swing: Swing): boolean
	return swing.combo[swing.step + 1] ~= nil
end

-- Is it time for the next swing of the combo?
function EnemySwing.linkDue(swing: Swing, now: number, attack: Attack, rules: Rules): boolean
	return swing.landed and EnemySwing.hasNext(swing) and now >= EnemySwing.hitAt(swing, attack) + rules.followUp.link
end

-- Can the next swing still reach a target that is dx, dy, dz away?
function EnemySwing.canFollow(dx: number, dy: number, dz: number, maxHeight: number, rules: Rules): boolean
	return math.abs(dy) <= maxHeight and math.sqrt(dx * dx + dz * dz) <= rules.startDistance + rules.followUp.lunge
end

-- The next swing of the combo, aimed anew. Only for a swing that hasNext.
function EnemySwing.follow(swing: Swing, dx: number, dz: number, now: number, rules: Rules, random: Random): Swing
	local aimX, aimZ = aim(dx, dz, swing.aimX, swing.aimZ)
	return make(swing.combo, swing.step + 1, now + (rules.lead or 0), random() * rules.followUp.holdMax, aimX, aimZ)
end

-- Drops the rest of the combo, so that this swing recovers in full
function EnemySwing.endCombo(swing: Swing): Swing
	local updated = table.clone(swing)
	updated.combo = table.freeze(table.move(swing.combo, 1, swing.step, 1, {}))
	return table.freeze(updated)
end

function EnemySwing.hitAt(swing: Swing, attack: Attack): number
	return swing.startedAt + attack.windUp + swing.hold
end

-- Turns after the target, dx and dz away, until the aim locks, and lands the swing at its hit. dx and dz are nil
-- without a target. While chasing (see chases) it turns after it also when locked. Returns the same swing when nothing
-- changes.
function EnemySwing.update(
	swing: Swing,
	now: number,
	dx: number?,
	dz: number?,
	attack: Attack,
	rules: Rules,
	chasing: boolean?
): Swing
	local hitAt = EnemySwing.hitAt(swing, attack)
	local aimX, aimZ = swing.aimX, swing.aimZ
	local locked = swing.locked or now >= hitAt - (attack.lockTime or rules.lockTime)
	if (not locked or chasing) and dx and dz then
		aimX, aimZ = aim(dx, dz, aimX, aimZ)
	end
	local landed = swing.landed or now >= hitAt
	local chases = chasing == true
	if
		aimX == swing.aimX
		and aimZ == swing.aimZ
		and locked == swing.locked
		and landed == swing.landed
		and chases == swing.chasing
	then
		return swing
	end
	local updated = table.clone(swing)
	updated.aimX, updated.aimZ, updated.locked, updated.landed = aimX, aimZ, locked, landed
	updated.chasing = chases
	return table.freeze(updated)
end

-- Until its lunge begins it runs after its target, so that backing away does not get out of reach
function EnemySwing.advances(swing: Swing, now: number, attack: Attack, rules: Rules): boolean
	return now < EnemySwing.hitAt(swing, attack) - rules.lungeTime
end

-- How much of the lunge is done, 0 to 1, eased. It is over lungeSettle before the hit, because other screens see the
-- body a little late, and it must have arrived there when the blade does.
function EnemySwing.lungeShare(swing: Swing, now: number, attack: Attack, rules: Rules): number
	local from = EnemySwing.hitAt(swing, attack) - rules.lungeTime
	local t = math.clamp((now - from) / (rules.lungeTime - (rules.lungeSettle or 0)), 0, 1)
	return t * t * (3 - 2 * t)
end

-- How much of a step forward along the aim can be taken before coming within stopDistance of the target, dx and dz away
function EnemySwing.lungeStep(swing: Swing, step: number, dx: number, dz: number, rules: Rules): number
	local along = dx * swing.aimX + dz * swing.aimZ
	local aside = dx * swing.aimZ - dz * swing.aimX
	local room = rules.stopDistance ^ 2 - aside ^ 2
	if room <= 0 or along <= 0 then
		return step -- the target is not in the way
	end
	return math.clamp(along - math.sqrt(room), 0, step)
end

function EnemySwing.hits(swing: Swing, dx: number, dy: number, dz: number, attack: Attack): boolean
	return HitShape.contains(dx, dy, dz, swing.aimX, swing.aimZ, attack.hit)
end

-- Does it reach a player outside its arc because they rolled? rolledAgo is how long ago their latest roll began, nil
-- without one. So that a roll cannot get away from an attack that must be guarded.
function EnemySwing.catches(dx: number, dy: number, dz: number, rolledAgo: number?, attack: Attack): boolean
	local range, time = attack.catchRange, attack.catchTime
	if not range or not time or not rolledAgo or rolledAgo > time then
		return false
	end
	return math.abs(dy) <= attack.hit.maxHeight and math.sqrt(dx * dx + dz * dz) <= range
end

-- Should it dash after this player? From the start of the lunge until catchFollow after the blade, while the hit
-- catches them because they rolled, so that the hit comes from the enemy and not from across the room. The damage
-- comes a little after the blade, and a roll carries on meanwhile. rolledAgo is as for catches.
function EnemySwing.chases(
	swing: Swing,
	now: number,
	dx: number,
	dy: number,
	dz: number,
	rolledAgo: number?,
	attack: Attack,
	rules: Rules
): boolean
	local hitAt = EnemySwing.hitAt(swing, attack)
	if not rolledAgo or now < hitAt - rules.lungeTime or now > hitAt + (attack.catchFollow or 0) then
		return false
	end
	local atBlade = rolledAgo + hitAt - now -- how long before the blade the roll began
	return atBlade >= 0 and EnemySwing.catches(dx, dy, dz, atBlade, attack)
end

-- The step of a chasing lunge towards a target this far away, flat. done and share are the shares of the lunge taken
-- before and now (see lungeShare). It closes the gap evenly, so that it is stopDistance away when the blade arrives,
-- and from then on stays there.
function EnemySwing.chaseStep(done: number, share: number, distance: number, rules: Rules): number
	local room = math.max(0, distance - rules.stopDistance)
	if share >= 1 then
		return room
	end
	return room * math.clamp((share - done) / (1 - done), 0, 1)
end

function EnemySwing.isOver(swing: Swing, now: number, attack: Attack): boolean
	return now >= EnemySwing.hitAt(swing, attack) + attack.recovery
end

-- When the next swing may start, after a random pause
function EnemySwing.nextAt(swing: Swing, attack: Attack, rules: Rules, random: Random): number
	local pause = rules.pause.min + random() * (rules.pause.max - rules.pause.min)
	return EnemySwing.hitAt(swing, attack) + attack.recovery + pause
end

return EnemySwing
