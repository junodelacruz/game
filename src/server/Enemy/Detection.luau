--!strict
-- How sure an enemy is that somebody is there: what it sees and hears, and how its detection meter fills and drains.
-- Plain values only. What it then does about it is in EnemyState. See docs/systems/enemy.md.
local Perception = require("./Perception")
local TargetChoice = require("./TargetChoice")

local Detection = {}

export type Rules = {
	instant: boolean, -- true turns the meter off: a player is noticed at once, as before
	suspiciousAt: number, -- meter at which it stops and turns to look
	investigateAt: number, -- meter at which it goes to see
	nearRate: number, -- meter per second for a player right in front of it
	farRate: number, -- the same at the far end of its sight
	edgeShare: number, -- share of the rate left at the side edge of its cone
	closeRate: number, -- meter per second for a player within closeRange but outside the cone
	drainRate: number, -- meter per second lost while it senses nothing
	loseTime: number, -- seconds without seeing or hearing its target before an alerted enemy starts searching
	hearing: {
		runSpeed: number, -- studs per second above which a player can be heard moving
		runRadius: number,
		runRate: number, -- meter per second
		fightRadius: number,
		fightLevel: number, -- the meter jumps to this at the sound of a swing or a roll
		cap: number, -- hearing alone never fills the meter past this
		sampleTime: number, -- seconds between two measurements of how fast players move
		noiseTime: number, -- seconds a swing or a roll can be heard after it starts
	},
	investigate: { lookTime: number, timeout: number },
	search: { lookTime: number, timeout: number },
	arrivalRadius: number, -- flat studs from the place it goes to see that count as there
	lookTurnRate: number, -- degrees per second it turns while looking around
}

export type Awareness = "unaware" | "suspicious" | "investigating" | "alerted" | "searching"

export type Sensed = {
	seen: TargetChoice.Candidate?, -- the one it sees best
	rate: number, -- how fast seeing fills the meter
	ran: TargetChoice.Candidate?, -- the nearest one it hears moving
	fought: TargetChoice.Candidate?, -- the nearest one it hears swinging or rolling
}

local function distanceOf(player: TargetChoice.Candidate): number
	return math.sqrt(player.dx * player.dx + player.dy * player.dy + player.dz * player.dz)
end

-- Meter per second for a player with nothing in between: 0 where it cannot see them
function Detection.sightRate(
	dx: number,
	dy: number,
	dz: number,
	facingX: number,
	facingZ: number,
	sight: Perception.Sight,
	rules: Rules
): number
	if not Perception.needsRay(dx, dy, dz, facingX, facingZ, sight) then
		return 0
	end
	local flat = math.sqrt(dx * dx + dz * dz)
	local cosine = if flat > 0 then (dx * facingX + dz * facingZ) / flat else 1
	local angle = math.deg(math.acos(math.clamp(cosine, -1, 1)))
	local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
	if angle > sight.halfAngle or distance > sight.range then
		return rules.closeRate -- only here because of closeRange
	end
	local far = math.clamp(distance / sight.range, 0, 1)
	local byDistance = rules.nearRate + (rules.farRate - rules.nearRate) * far
	local side = math.clamp(angle / sight.halfAngle, 0, 1)
	local rate = byDistance * (1 + (rules.edgeShare - 1) * side)
	-- Being very close behind the edge of the cone must never be safer than being behind it
	return if distance <= sight.closeRange then math.max(rate, rules.closeRate) else rate
end

-- What it sees and hears among these players. hasLineOfSight is only asked when the answer matters. Walls stop sight
-- but not sound.
function Detection.sense(
	players: { TargetChoice.Candidate },
	facingX: number,
	facingZ: number,
	sight: Perception.Sight,
	rules: Rules,
	hasLineOfSight: (id: TargetChoice.TargetId) -> boolean
): Sensed
	local sensed: Sensed = { rate = 0 }
	local ranAt, foughtAt = math.huge, math.huge
	for _, player in players do
		local rate = Detection.sightRate(player.dx, player.dy, player.dz, facingX, facingZ, sight, rules)
		if rate > sensed.rate and hasLineOfSight(player.id) then
			sensed.seen, sensed.rate = player, rate
		end
		local distance = distanceOf(player)
		if player.running and distance <= rules.hearing.runRadius and distance < ranAt then
			sensed.ran, ranAt = player, distance
		end
		if player.fighting and distance <= rules.hearing.fightRadius and distance < foughtAt then
			sensed.fought, foughtAt = player, distance
		end
	end
	return sensed
end

-- The meter after deltaTime seconds of this. It never drains below floor, for an enemy that is already wary.
function Detection.step(meter: number, sensed: Sensed, deltaTime: number, rules: Rules, floor: number): number
	local hearing = rules.hearing
	local after = meter
	if sensed.seen then
		after = meter + sensed.rate * deltaTime
	elseif sensed.ran then
		if meter < hearing.cap then
			after = math.min(hearing.cap, meter + hearing.runRate * deltaTime)
		end
	elseif not sensed.fought then
		after = math.max(math.min(floor, meter), meter - rules.drainRate * deltaTime)
	end
	if sensed.fought then
		after = math.max(after, hearing.fightLevel)
	end
	return math.clamp(math.max(after, floor), 0, 1)
end

-- The meter of an alerted enemy. Seeing its target fills it; hearing them holds it up to the hearing cap.
function Detection.hold(meter: number, seen: boolean, heard: boolean, deltaTime: number, rules: Rules): number
	if seen then
		return 1
	end
	local drained = math.max(0, meter - deltaTime / rules.loseTime)
	return if heard then math.max(drained, math.min(meter, rules.hearing.cap)) else drained
end

-- Did it move fast enough to be heard? dx and dz are how far it went in deltaTime seconds.
function Detection.isRunning(dx: number, dz: number, deltaTime: number, rules: Rules): boolean
	return deltaTime > 0 and math.sqrt(dx * dx + dz * dz) / deltaTime >= rules.hearing.runSpeed
end

-- What players are told, from the enemy's mode (see EnemyState) and whether it has a target
function Detection.awareness(mode: string, hasTarget: boolean): Awareness
	if mode == "suspicious" then
		return "suspicious"
	elseif mode == "investigate" then
		return "investigating"
	elseif mode == "search" then
		return "searching"
	elseif mode == "chase" or mode == "swing" or (mode == "flinch" and hasTarget) then
		return "alerted"
	end
	return "unaware"
end

return Detection
