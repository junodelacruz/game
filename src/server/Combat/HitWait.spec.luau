--!strict
local HitWait = require("./HitWait")

return {
	["a hit is due once the wait is over, and not before"] = function()
		local pending = { { at = 10 } }
		local due, waiting = HitWait.split(pending, 10.14, 0.15)
		assert(#due == 0 and waiting[1] == pending[1], "too soon")
		due, waiting = HitWait.split(pending, 10.16, 0.15)
		assert(due[1] == pending[1] and #waiting == 0, "expected it")
	end,
	["each hit waits for its own time"] = function()
		local first, second = { at = 10 }, { at = 10.1 }
		local due, waiting = HitWait.split({ first, second }, 10.2, 0.15)
		assert(#due == 1 and due[1] == first, "expected the first")
		assert(#waiting == 1 and waiting[1] == second, "expected the second to wait")
	end,
}
