--!strict
-- The rules of being pushed by a blow. Plain numbers only; the server moves enemies with them and each client its
-- own character.

local Knockback = {}

export type Kind = "hit" | "stagger" | "block" | "recoil" | "parried"
export type Outcome = "block" | "parry" | "break"

-- A push under way, along x, z (flat, one long)
export type Push = {
	x: number,
	z: number,
	distance: number,
	duration: number,
	startedAt: number,
	covered: number, -- the share of the distance already moved
}

-- How an enemy is pushed by a player's blow, nil for not at all. outcome is what its guard did, reeling whether the
-- blow stunned it or left it recovering, hurt whether it lost health, swinging whether its swing goes on.
function Knockback.enemyKind(outcome: Outcome?, reeling: boolean, hurt: boolean, swinging: boolean): Kind?
	if outcome == "break" or reeling then
		return "stagger"
	elseif outcome == "block" then
		return "block"
	elseif outcome == "parry" or not hurt or swinging then
		return nil
	end
	return "hit"
end

-- How the player who struck is pushed. stunned is whether a parry of their blow stunned them.
function Knockback.attackerKind(outcome: Outcome?, stunned: boolean, hurt: boolean): Kind?
	if outcome == "parry" then
		return if stunned then "stagger" else "parried"
	end
	return if outcome or hurt then "recoil" else nil
end

-- One long, from the pusher at fromX, fromZ to the pushed at toX, toZ; nil if they are on the same spot
function Knockback.away(fromX: number, fromZ: number, toX: number, toZ: number): (number?, number?)
	local x, z = toX - fromX, toZ - fromZ
	local length = math.sqrt(x * x + z * z)
	if length < 1e-3 then
		return nil, nil
	end
	return x / length, z / length
end

local function remaining(push: Push, now: number): number
	local left = 1 - push.covered
	return if now < push.startedAt + push.duration then push.distance * left else 0
end

-- The push after a blow: the new one, unless the one under way has farther to go, so that a small push does not cut a
-- big one short
function Knockback.start(current: Push?, x: number, z: number, distance: number, now: number, duration: number): Push?
	if not (distance > 0 and duration > 0) or (current and remaining(current, now) > distance) then
		return current
	end
	return { x = x, z = z, distance = distance, duration = duration, startedAt = now, covered = 0 }
end

-- The share of the distance covered after elapsed: fast at first, slowing to a stop
function Knockback.share(elapsed: number, duration: number): number
	local left = 1 - math.clamp(elapsed / duration, 0, 1)
	return 1 - left * left
end

-- How far to move now, and the push that is left, nil once it is over
function Knockback.advance(push: Push, now: number): (Push?, number, number)
	local share = Knockback.share(now - push.startedAt, push.duration)
	local step = push.distance * math.max(0, share - push.covered)
	local left: Push? = nil
	if share < 1 then
		local nextPush = table.clone(push)
		nextPush.covered = share
		left = nextPush
	end
	return left, push.x * step, push.z * step
end

-- How much of a move of wanted fits before walls met at these distances, nil for none
function Knockback.fit(wanted: number, clearance: number, ...: number?): number
	local fits = wanted
	for index = 1, select("#", ...) do
		local wall = select(index, ...) :: number?
		if wall then
			fits = math.min(fits, math.max(0, wall - clearance))
		end
	end
	return fits
end

return Knockback
