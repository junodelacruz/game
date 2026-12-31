--!strict
local AttackConfig = require("../Config/Attack")
local ChargeRules = require("./ChargeRules")

local SETTINGS = { holdTime = 0.2, fullTime = 1.1, damage = 50 }

return {
	["only a button kept down turns a swing into a charge"] = function()
		assert(ChargeRules.shouldCharge(true, 0.2, 0.2, 0.3), "held long enough")
		assert(not ChargeRules.shouldCharge(true, 0.1, 0.2, 0.3), "too soon")
		assert(not ChargeRules.shouldCharge(false, 0.25, 0.2, 0.3), "let go")
		assert(not ChargeRules.shouldCharge(true, 0.3, 0.2, 0.3), "the swing has already hit")
	end,
	["the server allows a charge a little early"] = function()
		assert(ChargeRules.longEnough(0.1, 0.2, 0.1), "within the slack")
		assert(not ChargeRules.longEnough(0.05, 0.2, 0.1), "too early")
	end,
	["only the press that started the swing can charge it"] = function()
		assert(ChargeRules.stillHeld(true, 1, 1), "the same press, held")
		assert(not ChargeRules.stillHeld(false, 1, 1), "let go")
		assert(not ChargeRules.stillHeld(true, 2, 1), "down again, from the next click")
		assert(ChargeRules.stillHeld(true, 2, 2), "a buffered press that is still held charges its own swing")
	end,
	["damage is all or nothing"] = function()
		for held, expected in { [0] = 20, [0.2] = 20, [0.6] = 20, [0.99] = 20, [1] = 50, [30] = 50 } do
			local actual = ChargeRules.damage(held, SETTINGS, 0.1, 20)
			assert(actual == expected, `{held}: {actual}, expected {expected}`)
		end
		assert(ChargeRules.damage(1.05, SETTINGS, 0.1, 20) == 50, "a little early still counts")
	end,
	["config: a charge starts before any swing hits, and the release fits its clip"] = function()
		local charge = AttackConfig.charge
		for number, hit in AttackConfig.combo.hits do
			assert(charge.holdTime < hit.hitTime, `attack {number} hits before a charge can start`)
		end
		assert(charge.holdTime < charge.fullTime, "full at once")
		assert(charge.damage > AttackConfig.combo.hits[1].damage, "a full charge is worth nothing")
		local release = charge.release
		assert(release.hitTime < release.recoverAt and release.recoverAt <= release.duration, "release out of order")
		assert(release.step[#release.step].time <= release.recoverAt, "the step is cut short")
	end,
}
