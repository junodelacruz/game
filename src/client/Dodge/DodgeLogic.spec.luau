--!strict
local DodgeLogic = require("./DodgeLogic")

local READY: DodgeLogic.Input =
	{ inCombat = true, alive = true, grounded = true, seated = false, typing = false, talking = false }

local function with(key: string, value: boolean): DodgeLogic.Input
	local input = table.clone(READY) :: any
	input[key] = value
	return input
end

return {
	["rolls when ready"] = function()
		assert(DodgeLogic.canDodge(READY), "expected a roll")
	end,
	["does not roll out of combat, dead, airborne, seated, typing or talking"] = function()
		for key, value in
			{ inCombat = false, alive = false, grounded = false, seated = true, typing = true, talking = true }
		do
			assert(not DodgeLogic.canDodge(with(key, value)), `rolled with {key} = {value}`)
		end
	end,
	["rolls where the keys point, at full length"] = function()
		local x, z = DodgeLogic.direction(0.5, 0, 0, -1)
		assert(x == 1 and z == 0, `got {x}, {z}`)
	end,
	["rolls forward with no key held"] = function()
		local x, z = DodgeLogic.direction(0, 0, 0, -0.8)
		assert(x == 0 and z == -1, `got {x}, {z}`)
	end,
	["has no direction without keys or a flat facing"] = function()
		assert(DodgeLogic.direction(0, 0, 0, 0) == nil, "expected none")
	end,
}
