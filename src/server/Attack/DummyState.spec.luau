--!strict
local DummyState = require("./DummyState")

local SETTINGS = { maxHealth = 50, refillDelay = 3, emptyRefillDelay = 1 }

return {
	["starts full"] = function()
		assert(DummyState.new(SETTINGS).health == 50, "expected full")
	end,
	["takes damage and schedules a refill"] = function()
		local state = DummyState.damage(DummyState.new(SETTINGS), 20, SETTINGS)
		assert(state.health == 30 and state.refillDelay == 3, "expected 30 and 3 seconds")
	end,
	["stops at 0 and refills sooner"] = function()
		local state = DummyState.damage(DummyState.new(SETTINGS), 80, SETTINGS)
		assert(state.health == 0 and state.refillDelay == 1, "expected 0 and 1 second")
		assert(DummyState.damage(state, 20, SETTINGS) == state, "an empty dummy takes nothing")
	end,
	["refills only if not hit since"] = function()
		local first = DummyState.damage(DummyState.new(SETTINGS), 10, SETTINGS)
		local second = DummyState.damage(first, 10, SETTINGS)
		assert(DummyState.refill(second, first, SETTINGS) == second, "the old refill must do nothing")
		assert(DummyState.refill(second, second, SETTINGS).health == 50, "expected full")
	end,
}
