--!strict
local HitWait = require("./HitWait")

return {
	["a hit is due once the wait is over, and not before"] = function()
		local pending = { { at = 10, wait = 0.15 } }
		local due, waiting = HitWait.split(pending, 10.14)
		assert(#due == 0 and waiting[1] == pending[1], "too soon")
		due, waiting = HitWait.split(pending, 10.16)
		assert(due[1] == pending[1] and #waiting == 0, "expected it")
	end,
	["each hit waits for its own time"] = function()
		local first, second = { at = 10, wait = 0.15 }, { at = 10.1, wait = 0.06 }
		local due, waiting = HitWait.split({ first, second }, 10.155)
		assert(#due == 1 and due[1] == first, "expected the first")
		assert(#waiting == 1 and waiting[1] == second, "expected the second to wait")
		due = HitWait.split({ second }, 10.17)
		assert(due[1] == second, "a short wait is over sooner")
	end,
	["the wait follows the ping, up to the cap"] = function()
		assert(math.abs(HitWait.forPing(0, 0.06, 0.15) - 0.06) < 1e-9, "no ping")
		assert(math.abs(HitWait.forPing(0.05, 0.06, 0.15) - 0.11) < 1e-9, "some ping")
		assert(HitWait.forPing(1, 0.06, 0.15) == 0.15, "a claimed high ping gets no more than the cap")
		assert(HitWait.forPing(0 / 0, 0.06, 0.15) == 0.15, "nonsense")
	end,
}
