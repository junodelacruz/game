--!strict
-- How an enemy moves while it fights and when it goes in to attack: it circles its target, backs off after its own
-- swing, and waits for an opening. So that the fight cannot stall, its patience runs out and it attacks anyway. Plain
-- values only. A state is never edited, and nothing changing returns the same table.

local Footwork = {}

export type Range = { min: number, max: number }
export type Window = { from: number, to: number } -- seconds since something happened
export type Rules = {
	engageRange: number, -- farther than this it just comes after its target
	radius: number, -- the distance it circles at
	band: number, -- this far off the radius it heads straight back to it
	retreatRadius: number, -- and the distance it backs off to after its own swing
	retreatTime: number,
	waitRadius: number, -- the distance it keeps while another enemy has the turn to attack
	speed: number, -- share of its speed while circling
	acceleration: number, -- how fast the way it moves turns, in units of direction per second
	switch: Range, -- how long it circles one way
	patience: Range, -- how long it waits for an opening before it attacks anyway
	-- A stare-off: instead, it circles a while, then stands behind its guard and waits for the target to do something
	stareChance: number,
	stareAfter: Range, -- circling before it
	stareTime: Range, -- the longest it stands, then it attacks
	stareBreakRange: number, -- a target that comes this close ends it
	stareAnswer: number, -- how long its guard stays after the target's swing, when that ends it
	stareParryChance: number, -- that it means to parry a swing at its stance
	whiff: Window, -- since the target swung: it is still recovering
	afterRoll: Window, -- since the target began a roll: it is ending, and the next is not ready
	heldGuard: number, -- a guard held this long is punished
}

export type State = {
	side: number, -- 1 or -1
	sideUntil: number,
	waitUntil: number?, -- its patience runs out then
	committed: boolean, -- it goes in to attack
	stareFrom: number?, -- this wait turns into a stare-off then
	staring: boolean?,
	retreatUntil: number?,
	waiting: boolean?, -- it is another enemy's turn
}

-- What the enemy can tell about its target
export type Info = {
	attackedAgo: number?,
	rolledAgo: number?,
	guardedFor: number?, -- seconds the guard has been up
	staggered: boolean?,
}
export type Opening = "stagger" | "guard" | "whiff" | "roll"

export type Situation = {
	distance: number, -- flat, to the target
	rested: boolean, -- the pause after its last swing is over
	opening: Opening?,
	urgent: boolean?, -- it answers a hit at once
	waiting: boolean?, -- another enemy has the turn: it neither goes in nor waits for an opening
}

export type Random = () -> number

function Footwork.new(): State
	return table.freeze({ side = 1, sideUntil = 0, committed = false })
end

local function between(range: Range, random: Random): number
	return range.min + random() * (range.max - range.min)
end

local function within(ago: number?, window: Window): boolean
	return ago ~= nil and ago >= window.from and ago <= window.to
end

function Footwork.openingOf(target: Info, rules: Rules): Opening?
	if target.staggered then
		return "stagger"
	elseif target.guardedFor and target.guardedFor >= rules.heldGuard then
		return "guard"
	elseif within(target.attackedAgo, rules.whiff) then
		return "whiff"
	elseif within(target.rolledAgo, rules.afterRoll) then
		return "roll"
	end
	return nil
end

local function changed(state: State, changes: (copy: any) -> ()): State
	local copy = table.clone(state)
	changes(copy)
	return table.freeze(copy)
end

-- Goes in to attack without waiting, as after it has blocked or parried
function Footwork.commit(state: State): State
	if state.committed then
		return state
	end
	return changed(state, function(copy)
		copy.committed, copy.retreatUntil = true, nil
		copy.stareFrom, copy.staring = nil, nil
	end)
end

function Footwork.step(state: State, now: number, situation: Situation, rules: Rules, random: Random): State
	local after = state
	if now >= state.sideUntil then
		local side = if random() < 0.5 then -1 else 1
		after = changed(after, function(copy)
			copy.side, copy.sideUntil = side, now + between(rules.switch, random)
		end)
	end
	if situation.waiting then
		if after.waiting and not after.committed and not after.waitUntil then
			return after
		end
		return changed(after, function(copy)
			copy.waiting, copy.committed = true, false
			copy.waitUntil, copy.stareFrom, copy.staring = nil, nil, nil
		end)
	elseif after.waiting then
		after = changed(after, function(copy)
			copy.waiting = nil
		end)
	end
	if situation.urgent then
		return Footwork.commit(after)
	elseif after.committed then
		return after
	elseif situation.distance > rules.engageRange then
		-- Too far to stare at: it waits anew once it is near again
		if not after.stareFrom then
			return after
		end
		return changed(after, function(copy)
			copy.waitUntil, copy.stareFrom, copy.staring = nil, nil, nil
		end)
	elseif not situation.rested then
		return after
	elseif situation.opening then
		return Footwork.commit(after)
	elseif not after.waitUntil then
		if random() < rules.stareChance then
			local stareFrom = now + between(rules.stareAfter, random)
			local waitUntil = stareFrom + between(rules.stareTime, random)
			return changed(after, function(copy)
				copy.stareFrom, copy.waitUntil = stareFrom, waitUntil
			end)
		end
		return changed(after, function(copy)
			copy.waitUntil = now + between(rules.patience, random)
		end)
	elseif now >= after.waitUntil or (after.staring and situation.distance <= rules.stareBreakRange) then
		return Footwork.commit(after)
	elseif after.stareFrom and not after.staring and now >= after.stareFrom then
		return changed(after, function(copy)
			copy.staring, copy.retreatUntil = true, nil
		end)
	end
	return after
end

-- Its swing is over: it backs off and starts waiting anew
function Footwork.afterSwing(state: State, now: number, rules: Rules): State
	return changed(state, function(copy)
		copy.committed, copy.waitUntil = false, nil
		copy.stareFrom, copy.staring = nil, nil
		copy.retreatUntil = now + rules.retreatTime
	end)
end

-- Something is in the way: circle the other way
function Footwork.flip(state: State, now: number, rules: Rules, random: Random): State
	return changed(state, function(copy)
		copy.side, copy.sideUntil = -state.side, now + between(rules.switch, random)
	end)
end

-- The way to move, at most one long, with the target dx, dz away. side 1 is to the enemy's right as it faces the target.
function Footwork.direction(state: State, now: number, dx: number, dz: number, rules: Rules): (number, number)
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance == 0 then
		return 0, 0
	end
	local towardX, towardZ = dx / distance, dz / distance
	local retreating = state.retreatUntil ~= nil and now < state.retreatUntil
	local radius = if state.waiting then rules.waitRadius elseif retreating then rules.retreatRadius else rules.radius
	local radial = math.clamp((distance - radius) / rules.band, -1, 1)
	local around = state.side * (1 - math.abs(radial) / 2)
	local x = towardX * radial - towardZ * around
	local z = towardZ * radial + towardX * around
	local length = math.sqrt(x * x + z * z)
	if length > 1 then
		return x / length, z / length
	end
	return x, z
end

-- Turns the way it moves toward the one it wants, at most maxChange, so that it never snaps round
function Footwork.smooth(x: number, z: number, wantedX: number, wantedZ: number, maxChange: number): (number, number)
	local dx, dz = wantedX - x, wantedZ - z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance <= maxChange or distance == 0 then
		return wantedX, wantedZ
	end
	local share = maxChange / distance
	return x + dx * share, z + dz * share
end

return Footwork
