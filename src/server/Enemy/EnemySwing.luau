--!strict
-- One swing of an enemy: when it may start, when it hits and what. Plain values only.
-- A swing is never edited. Its aim is set when it starts, so a player can step out of it.
local HitShape = require("../Attack/HitShape")

local EnemySwing = {}

export type Attack = {
	startDistance: number,
	hit: HitShape.Shape,
	windUp: number,
	duration: number,
	pause: number,
}

export type Swing = {
	startedAt: number,
	aimX: number, -- where the enemy faces for the whole swing, one long
	aimZ: number,
	landed: boolean, -- the hit moment has passed
}

-- Is a target close enough to swing at? Flat, like the hit, and no higher or lower than the hit reaches.
function EnemySwing.isClose(dx: number, dy: number, dz: number, attack: Attack): boolean
	return math.abs(dy) <= attack.hit.maxHeight and math.sqrt(dx * dx + dz * dz) <= attack.startDistance
end

-- Aims at a target that is dx, dz away. One on the same spot has no direction, so then it keeps its facing.
function EnemySwing.start(dx: number, dz: number, facingX: number, facingZ: number, now: number): Swing
	local distance = math.sqrt(dx * dx + dz * dz)
	return table.freeze({
		startedAt = now,
		aimX = if distance > 0 then dx / distance else facingX,
		aimZ = if distance > 0 then dz / distance else facingZ,
		landed = false,
	})
end

-- Lands the swing once its wind-up is over. Returns the same swing before that, and once it has landed.
function EnemySwing.update(swing: Swing, now: number, attack: Attack): Swing
	if swing.landed or now < swing.startedAt + attack.windUp then
		return swing
	end
	return table.freeze({ startedAt = swing.startedAt, aimX = swing.aimX, aimZ = swing.aimZ, landed = true })
end

function EnemySwing.hits(swing: Swing, dx: number, dy: number, dz: number, attack: Attack): boolean
	return HitShape.contains(dx, dy, dz, swing.aimX, swing.aimZ, attack.hit)
end

function EnemySwing.isOver(swing: Swing, now: number, attack: Attack): boolean
	return now >= swing.startedAt + attack.duration
end

function EnemySwing.nextAt(swing: Swing, attack: Attack): number
	return swing.startedAt + attack.duration + attack.pause
end

-- How fast the clip plays until it hits, so that it hits when the wind-up ends. After that it plays at 1.
function EnemySwing.windUpSpeed(clipHitTime: number, windUp: number): number
	return clipHitTime / windUp
end

return EnemySwing
