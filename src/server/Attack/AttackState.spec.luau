--!strict
local ComboRules = require("../../shared/Attack/ComboRules")
local AttackState = require("./AttackState")

local COMBO = {
	hits = {
		{ duration = 0.8, chainAt = 0.5 },
		{ duration = 0.8 },
	},
	resetDelay = 0.4,
}
local SLACK = { early = 0.1, late = 0.15 }

local function allows(last: AttackState.Last?, step: unknown, now: number): boolean
	return ComboRules.allows(last, step, now, COMBO, SLACK)
end

local function attack(state: AttackState.State, now: number, step: unknown?): AttackState.State
	return AttackState.request(state, true, step, now, allows)
end

local function swingStep(state: AttackState.State): number
	return assert(state.swing, "expected a swing").step
end

return {
	["a rolled out swing cannot land, and the combo carries on"] = function()
		local state = attack(AttackState.new(), 10, 1)
		local swing = assert(state.swing, "expected a swing")
		local rolled = AttackState.cancel(state, function(last)
			return ComboRules.afterRoll(last, 10.1, COMBO, 0.5)
		end)
		local _, landed = AttackState.land(rolled, swing, true)
		assert(not landed, "the hit must be lost")
		assert(swingStep(attack(rolled, 10.6, 2)) == 2, "expected step 2 as the roll ends")
	end,
	["starts a swing"] = function()
		assert(swingStep(attack(AttackState.new(), 10, 1)) == 1, "expected step 1")
	end,
	["a missing step counts as the first"] = function()
		local state = attack(AttackState.new(), 10)
		assert(swingStep(state) == 1, "expected step 1")
		assert(swingStep(attack(state, 10.8)) == 1, "expected step 1 again")
	end,
	["chains to the next step"] = function()
		local state = attack(attack(AttackState.new(), 10, 1), 10.5, 2)
		assert(swingStep(state) == 2, "expected step 2")
	end,
	["refuses a step out of order or not a step"] = function()
		local fresh = AttackState.new()
		assert(attack(fresh, 10, 2) == fresh, "cannot start at step 2")
		local state = attack(fresh, 10, 1)
		assert(attack(state, 10.5, 3) == state, "past the end")
		assert(attack(state, 10.5, "2") == state, "not a number")
	end,
	["refuses a player who is not ready"] = function()
		local state = AttackState.new()
		assert(AttackState.request(state, false, 1, 10, allows) == state, "expected refusal")
	end,
	["refuses a second attack until the cooldown is over"] = function()
		local state = attack(AttackState.new(), 10)
		assert(attack(state, 10.6) == state, "too soon")
		assert(attack(state, 10.75) ~= state, "within the slack")
	end,
	["lands once"] = function()
		local state = attack(AttackState.new(), 10)
		local swing = assert(state.swing, "expected a swing")
		local landed, hit = AttackState.land(state, swing, true)
		assert(hit, "expected a hit")
		local _, again = AttackState.land(landed, swing, true)
		assert(not again, "a swing must not land twice")
	end,
	["does not land if the player stopped being ready"] = function()
		local state = attack(AttackState.new(), 10)
		local swing = assert(state.swing, "expected a swing")
		local after, hit = AttackState.land(state, swing, false)
		assert(not hit and after.swing == nil, "expected the swing to be cancelled")
	end,
	["a respawn cancels the swing but keeps the cooldown"] = function()
		local state = attack(AttackState.new(), 10)
		local swing = assert(state.swing, "expected a swing")
		local respawned = AttackState.respawn(state)
		local _, hit = AttackState.land(respawned, swing, true)
		assert(not hit, "expected no hit")
		assert(attack(respawned, 10.2) == respawned, "expected the cooldown to remain")
	end,
}
