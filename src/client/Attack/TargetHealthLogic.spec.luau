--!strict
local TargetHealthLogic = require("./TargetHealthLogic")

return {
	["damage is the health lost"] = function()
		assert(TargetHealthLogic.damage(100, 80) == 20, "expected 20")
		assert(TargetHealthLogic.damage(15, 0) == 15, "expected the last hit to count")
	end,
	["a refill is no damage"] = function()
		assert(TargetHealthLogic.damage(0, 100) == 0, "expected 0")
		assert(TargetHealthLogic.damage(100, 100) == 0, "expected 0")
	end,
	["missing health is no damage"] = function()
		assert(TargetHealthLogic.damage(nil, 80) == 0, "expected 0 without a health before")
		assert(TargetHealthLogic.damage(80, nil) == 0, "expected 0 without a health now")
	end,
	["the bar fills with the share of health left"] = function()
		assert(TargetHealthLogic.fill(100, 100) == 1, "expected a full bar")
		assert(TargetHealthLogic.fill(25, 100) == 0.25, "expected a quarter")
		assert(TargetHealthLogic.fill(0, 100) == 0, "expected an empty bar")
	end,
	["the bar is empty without a usable health and maximum"] = function()
		assert(TargetHealthLogic.fill(nil, 100) == 0, "expected 0 without health")
		assert(TargetHealthLogic.fill(50, nil) == 0, "expected 0 without a maximum")
		assert(TargetHealthLogic.fill(0, 0) == 0, "expected 0, not a division by zero")
	end,
}
