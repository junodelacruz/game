--!strict
local ReactionRules = require("./ReactionRules")

-- Somebody facing -Z, so +X is to their right
local function from(toX: number, toZ: number): string
	return ReactionRules.direction(0, -1, toX, toZ, 45)
end

return {
	["direction: in front of the facing"] = function()
		assert(from(0, -5) == "front", "expected front")
		assert(from(3, -4) == "front" and from(-3, -4) == "front", "expected front within 45 degrees")
	end,
	["direction: farther round is a side"] = function()
		assert(from(5, 0) == "right", "expected right")
		assert(from(-5, 0) == "left", "expected left")
		assert(from(4, -3) == "right" and from(-4, -3) == "left", "expected a side past 45 degrees")
	end,
	["direction: from behind takes the nearer side"] = function()
		assert(from(1, 5) == "right", "expected right")
		assert(from(-1, 5) == "left", "expected left")
	end,
	["direction: follows the facing"] = function()
		-- Facing +X, so +Z is to the right
		assert(ReactionRules.direction(1, 0, 0, 5, 45) == "right", "expected right")
		assert(ReactionRules.direction(1, 0, 5, 0, 45) == "front", "expected front")
	end,
	["pick: a heavy blow staggers from any side"] = function()
		assert(ReactionRules.pick(30, 25, "left") == "stagger", "expected a stagger")
		assert(ReactionRules.pick(25, 25, "front") == "stagger", "expected a stagger at the limit")
		assert(ReactionRules.pick(20, 25, "left") == "left", "expected the side")
	end,
	["enemy: a flinch shows the side or the stagger"] = function()
		assert(ReactionRules.enemy(20, 35, true, false, "right") == "right", "expected the side")
		assert(ReactionRules.enemy(50, 35, true, false, "right") == "stagger", "expected a stagger")
	end,
	["enemy: without a flinch only a heavy blow outside a swing shows"] = function()
		assert(ReactionRules.enemy(20, 35, false, false, "front") == nil, "expected nothing")
		assert(ReactionRules.enemy(35, 35, false, false, "front") == "stagger", "expected a stagger")
		assert(ReactionRules.enemy(35, 35, false, true, "front") == nil, "expected nothing over a swing")
	end,
}
