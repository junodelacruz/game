--!strict
local HealingRules = require("./HealingRules")

local PER_SECOND = 0.01

local function heal(health: number, maxHealth: number, inCombat: boolean, elapsed: number): number
	return HealingRules.heal(health, maxHealth, inCombat, elapsed, PER_SECOND)
end

return {
	["heals a share of max health per second"] = function()
		assert(heal(50, 100, false, 1) == 51, "expected 1 of 100")
		assert(heal(50, 200, false, 1) == 52, "expected 2 of 200")
		assert(heal(50, 100, false, 3) == 53, "expected 3 seconds of healing")
	end,
	["does not heal in combat"] = function()
		assert(heal(50, 100, true, 1) == 50, "expected no change")
	end,
	["never heals the dead"] = function()
		assert(heal(0, 100, false, 1) == 0, "expected no change at 0")
	end,
	["stops at max health"] = function()
		assert(heal(99.5, 100, false, 1) == 100, "expected exactly max health")
		assert(heal(100, 100, false, 1) == 100, "expected no change at max health")
	end,
	["recognizes only Roblox's own heal script"] = function()
		assert(HealingRules.isDefaultHealScript("Health", "Script"), "expected the default script")
		assert(not HealingRules.isDefaultHealScript("Health", "NumberValue"), "expected other classes left alone")
		assert(not HealingRules.isDefaultHealScript("Health", "LocalScript"), "expected client scripts left alone")
		assert(not HealingRules.isDefaultHealScript("Animate", "Script"), "expected other names left alone")
	end,
}
