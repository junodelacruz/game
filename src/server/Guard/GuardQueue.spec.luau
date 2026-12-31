--!strict
local GuardQueue = require("./GuardQueue")

local function expect(actual: unknown, wanted: unknown)
	assert(actual == wanted, `{actual}, expected {wanted}`)
end

return {
	["a raise during a swing's tail waits, and happens once the swing is free"] = function()
		expect(GuardQueue.decide(true, 10.5, 10.4), "wait")
		expect(GuardQueue.decide(true, 10.5, 10.5), "raise")
	end,
	["with no swing the guard goes up at once"] = function()
		expect(GuardQueue.decide(true, nil, 10), "raise")
	end,
	["a raise refused for any other reason is not remembered"] = function()
		expect(GuardQueue.decide(false, 10.5, 10.4), "drop")
		expect(GuardQueue.decide(false, nil, 10), "drop")
	end,
	["a remembered guard is up from when the swing was free, not before the press"] = function()
		expect(GuardQueue.from(10.4, 10.5), 10.5)
		expect(GuardQueue.from(10.6, 10.5), 10.6)
		expect(GuardQueue.from(10.4, nil), 10.4)
	end,
}
