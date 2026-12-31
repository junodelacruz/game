--!strict
local PathRules = require("./PathRules")

local SETTINGS = { minInterval = 0.5, goalTolerance = 4 }
local LAST = { computedAt = 10, x = 100, y = 5, z = 0 }

-- The goal has moved this far since the last path
local function needsNew(usable: boolean, moved: number, now: number): boolean
	return PathRules.needsNew(LAST, usable, 100 + moved, 5, 0, now, SETTINGS)
end

return {
	["the first path is needed at once"] = function()
		assert(PathRules.needsNew(nil, false, 0, 0, 0, 0, SETTINGS), "expected a path")
	end,
	["a goal that moved more than the tolerance"] = function()
		assert(not needsNew(true, 4, 20), "at the tolerance")
		assert(needsNew(true, 4.01, 20), "past the tolerance")
		assert(PathRules.needsNew(LAST, true, 100, 10, 0, 20, SETTINGS), "height counts too")
	end,
	["a path that cannot be used, even to the same goal"] = function()
		assert(needsNew(false, 0, 20), "expected a path")
	end,
	["never sooner than the interval"] = function()
		for _, usable in { true, false } do
			assert(not needsNew(usable, 50, 10.49), "too soon")
			assert(needsNew(usable, 50, 10.5), "at the interval")
		end
	end,
}
