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

local function longEnough(held: number): boolean
	return held >= 0.1
end

local function release(state: AttackState.State, now: number): (AttackState.State, number?)
	local function after(at: number): AttackState.Last
		return ComboRules.afterCharge(at, COMBO, 0.6)
	end
	return AttackState.release(state, true, now, longEnough, after, 0.4)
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
	["a broken guard drops the pending swing, so it cannot land"] = function()
		local state = attack(AttackState.new(), 10, 1)
		local swing = assert(state.swing, "expected a swing")
		local staggered = AttackState.stagger(state)
		local _, landed = AttackState.land(staggered, swing, true)
		assert(not landed, "a staggered player's hit landed")
		assert(swingStep(attack(staggered, 10.9, 1)) == 1, "no new combo after the stagger")
	end,
	["a broken guard drops a charge"] = function()
		local charging = AttackState.charge(attack(AttackState.new(), 10, 1), true, 10.2, longEnough)
		local _, held = release(AttackState.stagger(charging), 11)
		assert(held == nil, "a staggered player's charged slash started")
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
	["a held swing becomes a charge and does not land"] = function()
		local state = attack(AttackState.new(), 10, 1)
		local swing = assert(state.swing, "expected a swing")
		local charging = AttackState.charge(state, true, 10.2, longEnough)
		assert(charging.chargeFrom == 10, "not charging")
		local _, landed = AttackState.land(charging, swing, true)
		assert(not landed, "the swing still landed")
	end,
	["a charge is refused too soon, without a swing or when not ready"] = function()
		local state = attack(AttackState.new(), 10, 1)
		assert(AttackState.charge(state, true, 10.05, longEnough) == state, "too soon")
		assert(AttackState.charge(state, false, 10.2, longEnough) == state, "not ready")
		local landed = AttackState.land(state, assert(state.swing, "expected a swing"), true)
		assert(AttackState.charge(landed, true, 10.4, longEnough) == landed, "it had hit already")
	end,
	["letting go swings and says how long it was held"] = function()
		local charging = AttackState.charge(attack(AttackState.new(), 10, 1), true, 10.2, longEnough)
		local released, held = release(charging, 12)
		assert(held == 2, "wrong hold time")
		local _, landed = AttackState.land(released, assert(released.swing, "expected a swing"), true)
		assert(landed, "the slash must land")
		assert(released.freeAt == 12.4, "when it may be cut short")
		assert(attack(released, 12.3, 1) == released, "attacked during the slash")
		assert(swingStep(attack(released, 12.7, 1)) == 1, "expected a new combo")
		assert(AttackState.charge(released, true, 12.01, longEnough) == released, "a slash was charged again")
	end,
	["letting go without a charge does nothing"] = function()
		local state = attack(AttackState.new(), 10, 1)
		local after, held = release(state, 12)
		assert(after == state and held == nil, "released a swing that never charged")
	end,
	["a dash swing lands once, and nothing chains from it"] = function()
		local function after(now: number): AttackState.Last
			return ComboRules.afterCharge(now, COMBO, 0.9)
		end
		local state = AttackState.dash(AttackState.new(), true, 10, allows, after, 0.6)
		local swing = assert(state.swing, "expected a swing")
		assert(swing.step == 0 and state.freeAt == 10.6, "wrong swing")
		local landedState, landed = AttackState.land(state, swing, true)
		assert(landed, "the dash must land")
		local _, again = AttackState.land(landedState, swing, true)
		assert(not again, "landed twice")
		assert(attack(state, 10.5, 2) == state, "chained from a dash")
		assert(swingStep(attack(state, 11, 1)) == 1, "expected a new combo")
		assert(AttackState.charge(state, true, 10.2, longEnough) == state, "a dash was charged")
	end,
	["a swing with another hit to come stays until the last, and a roll drops that one"] = function()
		local function after(now: number): AttackState.Last
			return ComboRules.afterCharge(now, COMBO, 0.9)
		end
		local state = AttackState.dash(AttackState.new(), true, 10, allows, after, 0.6)
		local swing = assert(state.swing, "expected a swing")
		local first, landed = AttackState.land(state, swing, true, true)
		assert(landed and first.swing == swing, "the first hit")
		local second, again = AttackState.land(first, swing, true, false)
		assert(again and second.swing == nil and second.freeAt == 10.6, "the second hit")
		local rolled = AttackState.cancel(first, function(last)
			return ComboRules.afterRoll(last, 10.3, COMBO, 0.5)
		end)
		local _, lost = AttackState.land(rolled, swing, true)
		assert(not lost, "the second hit came out of a roll")
		local dropped, refused = AttackState.land(state, swing, false, true)
		assert(not refused and dropped.swing == nil, "a swing that may not land stayed")
	end,
	["a dash swing is refused when not ready or in another swing"] = function()
		local function after(now: number): AttackState.Last
			return ComboRules.afterCharge(now, COMBO, 0.9)
		end
		local fresh = AttackState.new()
		assert(AttackState.dash(fresh, false, 10, allows, after, 0.6) == fresh, "dashed while not ready")
		local swinging = attack(fresh, 10, 1)
		assert(AttackState.dash(swinging, true, 10.2, allows, after, 0.6) == swinging, "dashed mid swing")
	end,
	["a roll or the guard drops the charge"] = function()
		local charging = AttackState.charge(attack(AttackState.new(), 10, 1), true, 10.2, longEnough)
		local rolled = AttackState.cancel(charging, function(last)
			return ComboRules.afterRoll(last, 10.5, COMBO, 0.5)
		end)
		for _, state in { rolled, AttackState.dropCharge(charging), AttackState.respawn(charging) } do
			local _, held = release(state, 11)
			assert(held == nil, "the charge survived")
			assert(swingStep(attack(state, 11, 1)) == 1, "expected a new combo")
		end
	end,
}
