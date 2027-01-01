--!strict
local Finishing = require("./Finishing")

return {
	["active from its start until its end"] = function()
		local who = {}
		Finishing.set(who, 10, 1.5)
		assert(not Finishing.isActive(who, 9.9), "wrong")
		assert(Finishing.isActive(who, 10), "wrong")
		assert(Finishing.isActive(who, 11.4), "wrong")
		assert(not Finishing.isActive(who, 11.5), "wrong")
		Finishing.clear(who)
		assert(not Finishing.isActive(who, 10), "wrong")
	end,
}
