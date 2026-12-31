--!strict
local Judge = require("./Judge")

return {
	["protects only from the press until the window ends"] = function()
		assert(Judge.protects(10, 10, 0.25), "at the hit")
		assert(Judge.protects(9.8, 10, 0.25), "before")
		assert(not Judge.protects(10.01, 10, 0.25), "after the hit")
		assert(not Judge.protects(9.7, 10, 0.25), "over")
		assert(not Judge.protects(nil, 10, 0.25), "never")
	end,
	["accepts a press made in time that arrives within the cap"] = function()
		assert(Judge.capped(10.05, 9.95, 10, 0.25, 0.15))
	end,
	["does not believe a claim older than the cap"] = function()
		assert(Judge.claimed(10.3, 9.9, 0.15) == 10.3 - 0.15, "clamped")
		assert(Judge.capped(10.14, 0, 10, 0.25, 0.15), "counted from 9.99, not from 0")
	end,
	["ignores a press that arrives after the wait"] = function()
		assert(not Judge.capped(10.2, 9.95, 10, 0.25, 0.15), "too late")
	end,
	["the cap lets a cheater dodge just after the hit"] = function()
		-- Pressed 0.14 s after the hit, with a claim of having pressed earlier: this is the price of the cap in PvP
		assert(Judge.capped(10.14, 9.95, 10, 0.25, 0.15), "believed")
		assert(not Judge.capped(10.16, 9.95, 10, 0.25, 0.15), "but not past the cap")
	end,
}
