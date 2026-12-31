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
}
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
	return EnemySwing.start(3, 0, -5, 1, 0, 10, RULES, rolls(0, 0.5))
end

return {
	["isClose: up to and including the start distance, measured flat"] = function()
		assert(EnemySwing.isClose(0, 0, 6, 4, RULES), "at the distance")
		assert(not EnemySwing.isClose(0, 0, 6.01, 4, RULES), "past the distance")
		assert(EnemySwing.isClose(0, -4, 6, 4, RULES), "at the height")
		assert(not EnemySwing.isClose(0, 4.01, 1, 4, RULES), "above what the hit reaches")
	end,
	["start: aims at the target, or keeps the facing on the same spot"] = function()
		local swing = EnemySwing.start(3, 3, 4, 0, -1, 10, RULES, rolls(0, 0))
		assert(near(swing.aimX, 0.6) and near(swing.aimZ, 0.8), "wrong aim")
		assert(swing.startedAt == 10 and not swing.landed and not swing.locked, "wrong start")
		local same = EnemySwing.start(3, 0, 0, 0, -1, 10, RULES, rolls(0, 0))
		assert(same.aimX == 0 and same.aimZ == -1, "wrong aim")
	end,
	["start: the random numbers pick the attack and the hold"] = function()
		for roll, attack in { [0] = 1, [0.34] = 2, [0.99] = 3 } do
			assert(EnemySwing.start(3, 0, -5, 0, -1, 0, RULES, rolls(roll, 0)).attack == attack, `roll {roll}`)
		end
		assert(near(EnemySwing.start(3, 0, -5, 0, -1, 0, RULES, rolls(0, 0.75)).hold, 0.3), "wrong hold")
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
	["isOver and nextAt: after the recovery, then a random pause"] = function()
		local swing = swinging()
		assert(not EnemySwing.isOver(swing, 11.29, ATTACK) and EnemySwing.isOver(swing, 11.3, ATTACK), "wrong end")
		assert(near(EnemySwing.nextAt(swing, ATTACK, RULES, rolls(0)), 11.7), "shortest pause")
		assert(near(EnemySwing.nextAt(swing, ATTACK, RULES, rolls(0.5)), 12), "middle pause")
	end,
}
