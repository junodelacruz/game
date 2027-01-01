--!strict
local EnemySwing = require("./EnemySwing")

local RULES = {
	startDistance = 6,
	holdMax = 0.4,
	pause = { min = 0.4, max = 1 },
	lockTime = 0.2,
	lungeTime = 0.3,
	strikeTime = 0.1,
	stopDistance = 4,
	followUp = { link = 0.1, windUp = 0.4, holdMax = 0.2, lunge = 5 },
}
local SINGLES = { { 1 }, { 2 }, { 3 } }
local ATTACK = {
	windUp = 0.6,
	recovery = 0.5,
	hit = { range = 7, halfAngle = 50, maxHeight = 4 },
	lunge = 8,
	flinchable = true,
}

local function near(actual: number, expected: number): boolean
	return math.abs(actual - expected) < 1e-9
end

-- Gives the values in order
local function rolls(...: number): EnemySwing.Random
	local values, index = { ... }, 0
	return function()
		index += 1
		return values[index]
	end
end

-- Aimed at -Z since time 10, held 0.2, so it locks at 10.6 and lands at 10.8
local function swinging(): EnemySwing.Swing
	return EnemySwing.start(SINGLES, 0, -5, 1, 0, 10, RULES, rolls(0, 0.5))
end

return {
	["start: with a lead the swing, and so its hit, starts later"] = function()
		local rules = table.clone(RULES) :: any
		rules.lead = 0.1
		local swing = EnemySwing.start(SINGLES, 0, -5, 1, 0, 10, rules, rolls(0, 0))
		assert(near(swing.startedAt, 10.1), "not announced ahead")
		assert(near(EnemySwing.hitAt(swing, ATTACK), 10.7), "the wind-up must stay whole")
	end,
	["lunge: over lungeSettle before the hit"] = function()
		local rules = table.clone(RULES) :: any
		rules.lungeSettle = 0.08
		assert(EnemySwing.lungeShare(swinging(), 10.49, ATTACK, rules) == 0, "not yet")
		assert(EnemySwing.lungeShare(swinging(), 10.72, ATTACK, rules) == 1, "arrived before the blade")
	end,
	["counter: one swing with its own wind-up and no hold"] = function()
		local rules = table.clone(RULES) :: any
		rules.counter = { attack = 2, windUp = 0.4, window = 1 }
		local swing = EnemySwing.counter(0, -5, 1, 0, 10, rules)
		assert(swing.counter and swing.attack == 2 and swing.hold == 0, "wrong swing")
		assert(not EnemySwing.hasNext(swing), "no follow-up")
		local attack = EnemySwing.attackOf(swing, { ATTACK, ATTACK }, rules)
		assert(near(EnemySwing.hitAt(swing, attack), 10.4), "its own wind-up")
	end,
	["isClose: up to and including the start distance, measured flat"] = function()
		assert(EnemySwing.isClose(0, 0, 6, 4, RULES), "at the distance")
		assert(not EnemySwing.isClose(0, 0, 6.01, 4, RULES), "past the distance")
		assert(EnemySwing.isClose(0, -4, 6, 4, RULES), "at the height")
		assert(not EnemySwing.isClose(0, 4.01, 1, 4, RULES), "above what the hit reaches")
	end,
	["start: aims at the target, or keeps the facing on the same spot"] = function()
		local swing = EnemySwing.start(SINGLES, 3, 4, 0, -1, 10, RULES, rolls(0, 0))
		assert(near(swing.aimX, 0.6) and near(swing.aimZ, 0.8), "wrong aim")
		assert(swing.startedAt == 10 and not swing.landed and not swing.locked, "wrong start")
		local same = EnemySwing.start(SINGLES, 0, 0, 0, -1, 10, RULES, rolls(0, 0))
		assert(same.aimX == 0 and same.aimZ == -1, "wrong aim")
	end,
	["start: the random numbers pick the attack and the hold"] = function()
		for roll, attack in { [0] = 1, [0.34] = 2, [0.99] = 3 } do
			assert(EnemySwing.start(SINGLES, 0, -5, 0, -1, 0, RULES, rolls(roll, 0)).attack == attack, `roll {roll}`)
		end
		assert(near(EnemySwing.start(SINGLES, 0, -5, 0, -1, 0, RULES, rolls(0, 0.75)).hold, 0.3), "wrong hold")
		assert(near(EnemySwing.hitAt(swinging(), ATTACK), 10.8), "the hold must delay the hit")
	end,
	["update: turns after the target until the aim locks"] = function()
		local turned = EnemySwing.update(swinging(), 10.59, 5, 0, ATTACK, RULES)
		assert(turned.aimX == 1 and turned.aimZ == 0 and not turned.locked, "expected it to turn")
		local locked = EnemySwing.update(turned, 10.6, 0, 5, ATTACK, RULES)
		assert(locked.locked and locked.aimX == 1 and locked.aimZ == 0, "expected the aim to stay")
		assert(EnemySwing.update(locked, 10.7, 0, 5, ATTACK, RULES) == locked, "expected no change")
	end,
	["update: lands exactly at the hit, once"] = function()
		local swing = swinging()
		assert(EnemySwing.update(swing, 10.1, 0, -5, ATTACK, RULES) == swing, "nothing changed")
		assert(not EnemySwing.update(swing, 10.79, nil, nil, ATTACK, RULES).landed, "too early")
		local landed = EnemySwing.update(swing, 10.8, nil, nil, ATTACK, RULES)
		assert(landed.landed and not swing.landed, "expected a new, landed swing")
		assert(EnemySwing.update(landed, 10.9, nil, nil, ATTACK, RULES) == landed, "landed twice")
	end,
	["advances: runs after the target until the lunge begins, the hold included"] = function()
		local swing = swinging()
		assert(EnemySwing.advances(swing, 10.49, ATTACK, RULES), "expected to run")
		assert(not EnemySwing.advances(swing, 10.51, ATTACK, RULES), "expected to lunge")
	end,
	["lungeShare: from none to all over the lunge time before the hit"] = function()
		local swing = swinging()
		assert(near(EnemySwing.lungeShare(swing, 10.5, ATTACK, RULES), 0), "too early")
		assert(near(EnemySwing.lungeShare(swing, 10.65, ATTACK, RULES), 0.5), "expected half way")
		assert(near(EnemySwing.lungeShare(swing, 10.8, ATTACK, RULES), 1), "expected all of it at the hit")
		assert(EnemySwing.lungeShare(swing, 11, ATTACK, RULES) == 1, "no more after it")
	end,
	["lungeStep: stops short of a target in the way, and only of that one"] = function()
		local swing = swinging()
		assert(EnemySwing.lungeStep(swing, 2, 0, -10, RULES) == 2, "far enough")
		assert(near(EnemySwing.lungeStep(swing, 2, 0, -5, RULES), 1), "expected to stop 4 short")
		assert(EnemySwing.lungeStep(swing, 2, 0, -3, RULES) == 0, "already close")
		assert(EnemySwing.lungeStep(swing, 2, 4, -3, RULES) == 2, "beside the way")
		assert(EnemySwing.lungeStep(swing, 2, 0, 3, RULES) == 2, "behind")
	end,
	["hits: along the aim, up to the range and angle"] = function()
		local swing = swinging()
		local inside, outside = math.rad(50), math.rad(50.1)
		assert(EnemySwing.hits(swing, 0, 0, -7, ATTACK), "at the range")
		assert(not EnemySwing.hits(swing, 0, 0, -7.01, ATTACK), "past the range")
		assert(EnemySwing.hits(swing, 5 * math.sin(inside), 0, -5 * math.cos(inside), ATTACK), "at the edge")
		assert(not EnemySwing.hits(swing, 5 * math.sin(outside), 0, -5 * math.cos(outside), ATTACK), "outside")
	end,
	["combo: the next swing starts link after the hit, aimed anew, faster and with less lunge"] = function()
		local first = EnemySwing.start({ { 1, 2 } }, 0, -5, 1, 0, 10, RULES, rolls(0, 0.5))
		assert(first.attack == 1 and first.step == 1 and EnemySwing.hasNext(first), "wrong start")
		assert(EnemySwing.attackOf(first, { ATTACK, ATTACK }, RULES) == ATTACK, "the first swing is as it is")
		assert(not EnemySwing.linkDue(first, 11, ATTACK, RULES), "it has not landed")
		local landed = EnemySwing.update(first, 10.8, nil, nil, ATTACK, RULES)
		assert(not EnemySwing.linkDue(landed, 10.89, ATTACK, RULES), "too soon")
		assert(EnemySwing.linkDue(landed, 10.9, ATTACK, RULES), "expected the next")

		local second = EnemySwing.follow(landed, 5, 0, 10.9, RULES, rolls(0.5))
		assert(second.attack == 2 and second.step == 2 and not EnemySwing.hasNext(second), "wrong follow-up")
		assert(second.aimX == 1 and second.aimZ == 0 and not second.landed and not second.locked, "wrong aim")
		assert(near(second.hold, 0.1), "wrong hold")
		local quick = EnemySwing.attackOf(second, { ATTACK, ATTACK }, RULES)
		assert(quick.windUp == 0.4 and quick.lunge == 5 and quick.recovery == 0.5, "wrong data")
		assert(ATTACK.windUp == 0.6 and ATTACK.lunge == 8, "the type's data changed")
		assert(near(EnemySwing.hitAt(second, quick), 11.4), "wrong hit time")
	end,
	["combo: ending it leaves this swing as the last"] = function()
		local first = EnemySwing.start({ { 1, 2, 1 } }, 0, -5, 1, 0, 10, RULES, rolls(0, 0))
		local ended = EnemySwing.endCombo(first)
		assert(not EnemySwing.hasNext(ended) and ended.attack == 1, "expected no more")
		assert(EnemySwing.hasNext(first), "the swing was edited")
	end,
	["combo: follows only a target its lunge can reach"] = function()
		assert(EnemySwing.canFollow(0, 0, 11, 4, RULES), "within the reach")
		assert(not EnemySwing.canFollow(0, 0, 11.01, 4, RULES), "too far")
		assert(not EnemySwing.canFollow(0, 4.01, 1, 4, RULES), "too high")
	end,
	["isOver and nextAt: after the recovery, then a random pause"] = function()
		local swing = swinging()
		assert(not EnemySwing.isOver(swing, 11.29, ATTACK) and EnemySwing.isOver(swing, 11.3, ATTACK), "wrong end")
		assert(near(EnemySwing.nextAt(swing, ATTACK, RULES, rolls(0)), 11.7), "shortest pause")
		assert(near(EnemySwing.nextAt(swing, ATTACK, RULES, rolls(0.5)), 12), "middle pause")
	end,
	["catches: only just after a roll, within reach and height"] = function()
		local attack = table.clone(ATTACK) :: any
		attack.catchRange, attack.catchTime = 18, 0.8
		assert(EnemySwing.catches(0, 0, 18, 0.8, attack), "at the limits")
		assert(not EnemySwing.catches(0, 0, 18.01, 0.1, attack), "too far")
		assert(not EnemySwing.catches(0, 0, 5, 0.81, attack), "rolled too long ago")
		assert(not EnemySwing.catches(0, 0, 5, nil, attack), "never rolled")
		assert(not EnemySwing.catches(0, 4.01, 5, 0.1, attack), "too high")
		assert(not EnemySwing.catches(0, 0, 5, 0.1, ATTACK), "no catch")
	end,
	["chases: a caught roll, from the lunge until a little after the blade"] = function()
		local attack = table.clone(ATTACK) :: any
		attack.catchRange, attack.catchTime, attack.catchFollow = 18, 0.8, 0.25
		local swing = swinging() -- lunges from 10.5, hits at 10.8
		local function chases(now: number, distance: number, rolledAgo: number?, with: any?): boolean
			return EnemySwing.chases(swing, now, 0, 0, -distance, rolledAgo, with or attack, RULES)
		end
		assert(chases(10.6, 14, 0.1) and chases(11, 14, 0.4), "expected it to go after them")
		assert(not chases(10.49, 14, 0.1), "before the lunge")
		assert(not chases(11.06, 14, 0.4), "too long after the blade")
		assert(not chases(10.9, 14, 0.05), "a roll begun after the blade was not caught")
		assert(not chases(10.7, 14, 0.75), "rolled too long before the blade")
		assert(not chases(10.6, 19, 0.1), "too far to be caught")
		assert(not chases(10.6, 14, nil), "never rolled")
		assert(not chases(10.6, 14, 0.1, ATTACK), "an attack without a catch")
	end,
	["chaseStep: closes the gap by the blade, then stays with the target"] = function()
		assert(EnemySwing.chaseStep(0.2, 0.2, 14, RULES) == 0, "moved without lunging on")
		assert(near(EnemySwing.chaseStep(0.5, 0.75, 14, RULES), 5), "half of what is left to close")
		assert(near(EnemySwing.chaseStep(0.9, 1, 14, RULES), 10), "all of it at the blade")
		assert(near(EnemySwing.chaseStep(1, 1, 7, RULES), 3), "and after it")
		assert(EnemySwing.chaseStep(1, 1, 3, RULES) == 0, "never pulls back")
	end,
	["update: a chasing swing turns after its target also when locked"] = function()
		local locked = EnemySwing.update(swinging(), 10.65, 0, -5, ATTACK, RULES)
		assert(locked.locked and not locked.chasing, "expected a plain locked swing")
		local turned = EnemySwing.update(locked, 10.7, 5, 0, ATTACK, RULES, true)
		assert(turned.chasing and turned.locked and near(turned.aimX, 1), "did not turn after it")
		local after = EnemySwing.update(turned, 10.72, 0, 5, ATTACK, RULES, false)
		assert(not after.chasing and near(after.aimX, 1), "turned without chasing")
	end,
	["start and update: an attack's own hold and lock time take the place of the type's"] = function()
		local attack = table.clone(ATTACK) :: any
		attack.holdMax, attack.lockTime = 0.1, 0.05
		local swing = EnemySwing.start({ { 1 } }, 0, -5, 0, -1, 10, RULES, rolls(0, 0.5), { attack })
		assert(near(swing.hold, 0.05), "wrong hold")
		local late = EnemySwing.update(swing, 10.59, 5, 0, attack, RULES)
		assert(not late.locked and late.aimX == 1, "locked at the type's time")
		assert(EnemySwing.update(late, 10.6, 0, 5, attack, RULES).locked, "expected it to lock")
	end,
}
