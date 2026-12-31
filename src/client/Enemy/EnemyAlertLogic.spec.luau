--!strict
local EnemyAlertLogic = require("./EnemyAlertLogic")

local function look(awareness: unknown, meter: unknown, alertedFor: number?)
	return EnemyAlertLogic.look(awareness, meter, alertedFor or 0, 1.5)
end

return {
	["nothing over an unaware enemy with an empty meter, or one without attributes"] = function()
		assert(look("unaware", 0) == nil, "expected nothing")
		assert(look(nil, nil) == nil, "expected nothing")
	end,
	["a bar without a sign as the meter starts to fill"] = function()
		local shown = assert(look("unaware", 0.1), "expected a bar")
		assert(shown.fill == 0.1 and shown.sign == "", "wrong look")
	end,
	["a question mark while it wonders, looks or searches"] = function()
		assert(assert(look("suspicious", 0.3), "shown").kind == "suspicious", "kind")
		assert(assert(look("investigating", 0.7), "shown").sign == "?", "sign")
		assert(assert(look("searching", 0.6), "shown").kind == "investigating", "kind")
	end,
	["an alert sign that goes after a moment"] = function()
		local shown = assert(look("alerted", 1, 1), "expected the sign")
		assert(shown.sign == "!" and shown.fill == 1, "wrong look")
		assert(look("alerted", 1, 1.5) == nil, "expected it to be gone")
	end,
	["a bad meter value does not break the bar"] = function()
		assert(assert(look("suspicious", 7), "shown").fill == 1, "too full")
		assert(assert(look("suspicious", 0 / 0), "shown").fill == 0, "NaN")
	end,
}
