--!strict
local Knockback = require("./Knockback")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local function push(distance: number, now: number): Knockback.Push
	return Knockback.start(nil, 1, 0, distance, now, 0.2) :: Knockback.Push
end

return {
	["away: points from the pusher to the pushed"] = function()
		local x, z = Knockback.away(0, 0, 0, -5)
		assert(x == 0 and z == -1, "expected -Z")
		x, z = Knockback.away(3, 4, 0, 0)
		assert(near(x :: number, -0.6) and near(z :: number, -0.8), "expected one long")
	end,
	["away: nothing on the same spot"] = function()
		assert(Knockback.away(2, 2, 2, 2) == nil, "expected nil")
	end,
	["advance: the steps add up to the distance and then it is over"] = function()
		local current: Knockback.Push? = push(4, 0)
		local total = 0
		for frame = 1, 20 do
			if current then
				local left, x, z = Knockback.advance(current, frame / 60)
				current, total = left, total + x
				assert(z == 0, "expected no sideways move")
			end
		end
		assert(near(total, 4), `expected 4, got {total}`)
		assert(current == nil, "expected it to be over")
	end,
	["advance: most of it happens early"] = function()
		local _, x = Knockback.advance(push(4, 0), 0.1)
		assert(near(x, 3), `expected 3, got {x}`)
	end,
	["start: nothing for no distance"] = function()
		assert(Knockback.start(nil, 1, 0, 0, 0, 0.2) == nil, "expected nil")
	end,
	["start: a small push does not cut a big one short"] = function()
		local big = push(4, 0)
		assert(Knockback.start(big, 0, 1, 0.4, 0.01, 0.2) == big, "expected the big push")
	end,
	["start: a push replaces one that has little left"] = function()
		local spent = Knockback.advance(push(4, 0), 0.18) :: Knockback.Push
		local after = Knockback.start(spent, 0, 1, 1.5, 0.18, 0.2) :: Knockback.Push
		assert(after.z == 1 and after.distance == 1.5, "expected the new push")
		local late = Knockback.start(push(4, 0), 0, 1, 1, 5, 0.2) :: Knockback.Push
		assert(late.distance == 1, "expected the old one to be over")
	end,
	["enemy: a stun or a broken guard staggers"] = function()
		assert(Knockback.enemyKind(nil, true, true, false) == "stagger", "expected a stagger")
		assert(Knockback.enemyKind("break", false, false, false) == "stagger", "expected a stagger")
		assert(Knockback.enemyKind(nil, true, true, true) == "stagger", "expected a stagger over a swing")
	end,
	["enemy: a plain hit pushes, but not out of a swing"] = function()
		assert(Knockback.enemyKind(nil, false, true, false) == "hit", "expected a hit")
		assert(Knockback.enemyKind(nil, false, true, true) == nil, "expected no push mid-swing")
		assert(Knockback.enemyKind(nil, false, false, false) == nil, "expected no push without damage")
	end,
	["enemy: its guard"] = function()
		assert(Knockback.enemyKind("block", false, false, false) == "block", "expected a block")
		assert(Knockback.enemyKind("parry", false, false, false) == nil, "expected no push on its parry")
	end,
	["attacker: recoil, parried and stunned"] = function()
		assert(Knockback.attackerKind(nil, false, true) == "recoil", "expected recoil")
		assert(Knockback.attackerKind("block", false, false) == "recoil", "expected recoil off a guard")
		assert(Knockback.attackerKind("parry", false, false) == "parried", "expected parried")
		assert(Knockback.attackerKind("parry", true, false) == "stagger", "expected a stagger")
		assert(Knockback.attackerKind(nil, false, false) == nil, "expected nothing")
	end,
	["fit: stops short of the nearest wall"] = function()
		assert(Knockback.fit(2, 0.1, nil, nil) == 2, "expected all of it")
		assert(near(Knockback.fit(2, 0.1, 1.5, 0.6), 0.5), "expected to stop short")
		assert(Knockback.fit(2, 0.1, nil, 0.05) == 0, "expected no move")
	end,
}
