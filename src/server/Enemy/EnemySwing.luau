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
}
export type Rules = {
	startDistance: number,
	holdMax: number,
	pause: { min: number, max: number },
	lockTime: number,
	lungeTime: number,
	strikeTime: number,
	stopDistance: number,
}

export type Swing = {
	attack: number, -- which of the type's attacks
	startedAt: number,
	hold: number, -- how long the raised pose is held on top of the wind-up
	aimX: number, -- where it faces and hits, one long
	aimZ: number,
	locked: boolean, -- it no longer turns
	landed: boolean, -- the hit moment has passed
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

-- Picks one of count attacks and a hold, and aims at a target that is dx, dz away
function EnemySwing.start(
	count: number,
	dx: number,
	dz: number,
	facingX: number,
	facingZ: number,
	now: number,
	rules: Rules,
	random: Random
): Swing
	local attack = math.min(count, 1 + math.floor(random() * count))
	local aimX, aimZ = aim(dx, dz, facingX, facingZ)
	return table.freeze({
		attack = attack,
		startedAt = now,
		hold = random() * rules.holdMax,
		aimX = aimX,
		aimZ = aimZ,
		locked = false,
		landed = false,
	})
end

function EnemySwing.hitAt(swing: Swing, attack: Attack): number
	return swing.startedAt + attack.windUp + swing.hold
end

-- Turns after the target, dx and dz away, until the aim locks, and lands the swing at its hit. dx and dz are nil
-- without a target. Returns the same swing when nothing changes.
function EnemySwing.update(swing: Swing, now: number, dx: number?, dz: number?, attack: Attack, rules: Rules): Swing
	local hitAt = EnemySwing.hitAt(swing, attack)
	local aimX, aimZ = swing.aimX, swing.aimZ
	local locked = swing.locked or now >= hitAt - rules.lockTime
	if not locked and dx and dz then
		aimX, aimZ = aim(dx, dz, aimX, aimZ)
	end
	local landed = swing.landed or now >= hitAt
	if aimX == swing.aimX and aimZ == swing.aimZ and locked == swing.locked and landed == swing.landed then
		return swing
	end
	local updated = table.clone(swing)
	updated.aimX, updated.aimZ, updated.locked, updated.landed = aimX, aimZ, locked, landed
	return table.freeze(updated)
end

-- Until its lunge begins it runs after its target, so that backing away does not get out of reach
function EnemySwing.advances(swing: Swing, now: number, attack: Attack, rules: Rules): boolean
	return now < EnemySwing.hitAt(swing, attack) - rules.lungeTime
end

-- How much of the lunge is done, 0 to 1, eased
function EnemySwing.lungeShare(swing: Swing, now: number, attack: Attack, rules: Rules): number
	local from = EnemySwing.hitAt(swing, attack) - rules.lungeTime
	local t = math.clamp((now - from) / rules.lungeTime, 0, 1)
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

function EnemySwing.isOver(swing: Swing, now: number, attack: Attack): boolean
	return now >= EnemySwing.hitAt(swing, attack) + attack.recovery
end

-- When the next swing may start, after a random pause
function EnemySwing.nextAt(swing: Swing, attack: Attack, rules: Rules, random: Random): number
	local pause = rules.pause.min + random() * (rules.pause.max - rules.pause.min)
	return EnemySwing.hitAt(swing, attack) + attack.recovery + pause
end

return EnemySwing
