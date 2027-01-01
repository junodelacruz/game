--!strict
local DodgeConfig = require("../Config/Dodge")
local Stamina = require("./Stamina")

local RULES = { max = 100, cost = 25, regen = 30, delay = 0.8 }

local function spend(state: Stamina.State?, now: number): Stamina.State
	return Stamina.spend(state, now, RULES)
end

return {
	["starts full"] = function()
		assert(Stamina.value(nil, 10, RULES) == 100, "not full")
		assert(Stamina.canSpend(nil, 10, RULES, 0))
	end,
	["runs out after as many rolls as it holds"] = function()
		local state: Stamina.State? = nil
		for index = 0, 3 do
			assert(Stamina.canSpend(state, index * 0.6, RULES, 0), `roll {index + 1} refused`)
			state = spend(state, index * 0.6)
		end
		assert(not Stamina.canSpend(state, 2.4, RULES, 0), "a fifth roll")
	end,
	["fills only after the delay, up to the max"] = function()
		local state = spend(nil, 10)
		assert(math.abs(Stamina.value(state, 10.8, RULES) - 75) < 1e-9, "filled during the delay")
		assert(math.abs(Stamina.value(state, 11.3, RULES) - 90) < 1e-9, "wrong rate")
		assert(Stamina.value(state, 60, RULES) == 100, "over the max")
	end,
	["the server allows a roll that arrives a little early"] = function()
		local state = { value = 0, spentAt = 10 }
		local ready = 10 + RULES.delay + RULES.cost / RULES.regen
		assert(not Stamina.canSpend(state, ready - 0.05, RULES, 0), "too soon")
		assert(Stamina.canSpend(state, ready - 0.05, RULES, 0.1))
	end,
	["config: three or four rolls from full, and spam cannot keep them coming"] = function()
		local rules = DodgeConfig.stamina
		local rolls = math.floor(rules.max / rules.cost)
		assert(rolls >= 3 and rolls <= 4, `{rolls} rolls`)
		-- Once empty, the wait for one roll is longer than a roll and the gap, so rolls come apart
		assert(
			rules.delay + rules.cost / rules.regen > DodgeConfig.duration + DodgeConfig.gap,
			"rolls do not come apart"
		)
	end,
}
