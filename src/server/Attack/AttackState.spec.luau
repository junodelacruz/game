--!strict
local AttackState = require("./AttackState")

local TIMING = { duration = 0.8, cooldownSlack = 0.1 }

local function attack(state: AttackState.State, now: number): AttackState.State
	return AttackState.request(state, 0, true, now, TIMING)
end

return {
	["starts a swing with the aim, within a turn"] = function()
		local state = AttackState.request(AttackState.new(), -90, true, 10, TIMING)
		assert(state.swing and state.swing.yaw == 270, "expected a swing at 270")
	end,
	["refuses an aim that is not a finite number"] = function()
		local state = AttackState.new()
		for _, value in { "0", true, {}, 0 / 0, math.huge, -math.huge } :: { any } do
			assert(AttackState.request(state, value, true, 10, TIMING) == state, `accepted {value}`)
		end
		assert(AttackState.request(state, nil, true, 10, TIMING) == state, "accepted nil")
	end,
	["refuses a player who is not ready"] = function()
		local state = AttackState.new()
		assert(AttackState.request(state, 0, false, 10, TIMING) == state, "expected refusal")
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
