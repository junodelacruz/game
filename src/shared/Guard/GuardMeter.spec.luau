--!strict
local GuardConfig = require("../Config/Guard")
local Swordsman = require("../Config/Enemies/Swordsman")
local GuardMeter = require("./GuardMeter")

local SETTINGS = {
	max = 100,
	holdDrain = 10,
	blockCost = 1.5,
	parryRestore = 25,
	regen = 20,
	regenDelay = 1,
	breakStagger = 0.8,
	breakCooldown = 3,
}

local function near(actual: number, expected: number)
	assert(math.abs(actual - expected) < 1e-9, `{actual}, expected {expected}`)
end

local function guarding(): GuardMeter.State
	return GuardMeter.setGuarding(GuardMeter.new(0, SETTINGS), true, 0, SETTINGS)
end

return {
	["holding drains it until it breaks, at the moment it runs out"] = function()
		near(GuardMeter.advance(guarding(), 4, SETTINGS).value, 60)
		local state = GuardMeter.advance(guarding(), 30, SETTINGS)
		near(state.brokenAt :: number, 10)
		assert(state.value == 0 and not state.guarding, "not broken")
	end,
	["a broken guard staggers, and cannot go up until the cooldown is over"] = function()
		local state = GuardMeter.advance(guarding(), 10, SETTINGS)
		assert(GuardMeter.isStaggered(state, 10.7, SETTINGS), "no stagger")
		assert(not GuardMeter.isStaggered(state, 10.9, SETTINGS), "stagger too long")
		assert(not GuardMeter.setGuarding(state, true, 12.9, SETTINGS).guarding, "up during the cooldown")
		assert(GuardMeter.setGuarding(state, true, 13, SETTINGS).guarding, "not up after it")
	end,
	["it refills while down, after a moment"] = function()
		local down = GuardMeter.setGuarding(guarding(), false, 5, SETTINGS)
		near(GuardMeter.advance(down, 6, SETTINGS).value, 50)
		near(GuardMeter.advance(down, 7, SETTINGS).value, 70)
		near(GuardMeter.advance(down, 60, SETTINGS).value, 100)
		-- The same in small steps
		local state = down
		for step = 1, 20 do
			state = GuardMeter.advance(state, 5 + step / 10, SETTINGS)
		end
		near(state.value, 70)
	end,
	["a heavy blow costs more, and the one that empties it breaks it"] = function()
		near(GuardMeter.blocked(guarding(), 15, 0, SETTINGS).value, 77.5)
		near(GuardMeter.blocked(guarding(), 30, 0, SETTINGS).value, 55)
		local state = guarding()
		for _ = 1, 3 do
			state = GuardMeter.blocked(state, 30, 0, SETTINGS)
		end
		assert(state.brokenAt == 0 and not state.guarding, "three heavy blows did not break it")
		assert(GuardMeter.blocked(state, 30, 1, SETTINGS).brokenAt == 0, "broke again while broken")
	end,
	["a parry gives some back, up to the full meter"] = function()
		local state = GuardMeter.blocked(guarding(), 30, 0, SETTINGS)
		near(GuardMeter.parried(state, 0, SETTINGS).value, 80)
		near(GuardMeter.parried(guarding(), 0, SETTINGS).value, 100)
	end,
	["a stamp from before the latest look changes nothing but the guard"] = function()
		local state = GuardMeter.advance(GuardMeter.new(0, SETTINGS), 5, SETTINGS)
		local raised = GuardMeter.setGuarding(state, true, 4.9, SETTINGS)
		assert(raised.guarding and raised.at == 5, "time ran backwards")
	end,
	["config: holding forever breaks the guard, and the heavy thrust costs most"] = function()
		local meter = GuardConfig.meter
		assert(meter.holdDrain > 0, "holding is free")
		assert(meter.breakStagger <= meter.breakCooldown, "the guard goes up during its own stagger")
		local heavy = Swordsman.attacks[3].damage * meter.blockCost
		assert(heavy > Swordsman.attacks[1].damage * meter.blockCost, "the thrust costs no more")
		assert(heavy < meter.max, "one blow breaks a full guard")
	end,
}
