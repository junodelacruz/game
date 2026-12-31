--!strict
local EnemySwing = require("./EnemySwing")

local ATTACK = {
	startDistance = 6,
	hit = { range = 7, halfAngle = 50, maxHeight = 4 },
	windUp = 0.6,
	duration = 1.1,
	pause = 1,
}

local function near(actual: number, expected: number): boolean
	return math.abs(actual - expected) < 1e-9
end

return {
	["isClose: up to and including the start distance, measured flat"] = function()
		assert(EnemySwing.isClose(0, 0, 6, ATTACK), "at the distance")
		assert(not EnemySwing.isClose(0, 0, 6.01, ATTACK), "past the distance")
		assert(EnemySwing.isClose(0, -4, 6, ATTACK), "at the height")
		assert(not EnemySwing.isClose(0, 4.01, 1, ATTACK), "above what the hit reaches")
	end,
	["start: aims at the target"] = function()
		local swing = EnemySwing.start(3, 4, 0, -1, 10)
		assert(near(swing.aimX, 0.6) and near(swing.aimZ, 0.8), "wrong aim")
		assert(swing.startedAt == 10 and not swing.landed, "wrong start")
	end,
	["start: keeps the facing for a target on the same spot"] = function()
		local swing = EnemySwing.start(0, 0, 0, -1, 10)
		assert(swing.aimX == 0 and swing.aimZ == -1, "wrong aim")
	end,
	["update: lands exactly at the end of the wind-up, once"] = function()
		local swing = EnemySwing.start(0, -5, 0, -1, 10)
		assert(EnemySwing.update(swing, 10.59, ATTACK) == swing, "too early")
		local landed = EnemySwing.update(swing, 10.6, ATTACK)
		assert(landed.landed and not swing.landed, "expected a new, landed swing")
		assert(landed.aimX == swing.aimX and landed.aimZ == swing.aimZ, "the aim moved")
		assert(EnemySwing.update(landed, 10.7, ATTACK) == landed, "landed twice")
	end,
	["hits: along the aim, up to the range and angle"] = function()
		local swing = EnemySwing.start(0, -5, 1, 0, 10)
		local inside, outside = math.rad(50), math.rad(50.1)
		assert(EnemySwing.hits(swing, 0, 0, -7, ATTACK), "at the range")
		assert(not EnemySwing.hits(swing, 0, 0, -7.01, ATTACK), "past the range")
		assert(EnemySwing.hits(swing, 5 * math.sin(inside), 0, -5 * math.cos(inside), ATTACK), "at the edge")
		assert(not EnemySwing.hits(swing, 5 * math.sin(outside), 0, -5 * math.cos(outside), ATTACK), "outside")
	end,
	["isOver and nextAt: after the whole swing, then the pause"] = function()
		local swing = EnemySwing.start(0, -5, 0, -1, 10)
		assert(not EnemySwing.isOver(swing, 11.09, ATTACK) and EnemySwing.isOver(swing, 11.1, ATTACK), "wrong end")
		assert(near(EnemySwing.nextAt(swing, ATTACK), 12.1), "wrong next swing")
	end,
	["windUpSpeed: the clip hits when the wind-up ends"] = function()
		assert(near(EnemySwing.windUpSpeed(9 / 30, 0.6), 0.5), "expected half speed")
		assert(near(EnemySwing.windUpSpeed(0.3, 0.3), 1), "expected normal speed")
		assert(near(EnemySwing.windUpSpeed(0.3, 0.7) * 0.7, 0.3), "expected the clip to be at its hit")
	end,
}
