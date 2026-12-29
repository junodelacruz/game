--!strict
local AreaMath = require("./AreaMath")

local function contains(x: number, y: number, z: number): boolean
	return AreaMath.contains(x, y, z, 10, 20, 30)
end

return {
	["contains points inside"] = function()
		assert(contains(0, 0, 0), "expected the centre inside")
		assert(contains(-4, 9, -14), "expected a corner region inside")
	end,
	["excludes points past any face"] = function()
		assert(not contains(5.1, 0, 0) and not contains(-5.1, 0, 0), "expected outside on x")
		assert(not contains(0, 10.1, 0) and not contains(0, -10.1, 0), "expected outside on y")
		assert(not contains(0, 0, 15.1) and not contains(0, 0, -15.1), "expected outside on z")
	end,
	["counts the faces as inside"] = function()
		assert(contains(5, 10, 15) and contains(-5, -10, -15), "expected the faces inside")
	end,
}
