--!strict
local LineRules = require("./LineRules")

type Part = { name: string, transparency: number, hiddenFrom: string? }

local CONFIG = { invisibleFrom = 1, maxInvisibleParts = 3 }

-- A line through these parts, in order. hiddenFrom is the direction whose ray starts inside the part.
local function check(parts: { Part }): (boolean, number)
	local casts = 0
	local clear = LineRules.isClear(function(backward: boolean, ignored: { Part }): LineRules.Hit<Part>?
		casts += 1
		assert(casts < 100, "expected the casting to end")
		local direction = if backward then "backward" else "forward"
		for i = 1, #parts do
			local part = parts[if backward then #parts + 1 - i else i]
			if part.hiddenFrom ~= direction and not table.find(ignored, part) then
				return { part = part, transparency = part.transparency }
			end
		end
		return nil
	end, CONFIG)
	return clear, casts
end

local function invisible(count: number): { Part }
	local parts: { Part } = {}
	for i = 1, count do
		table.insert(parts, { name = `invisible {i}`, transparency = 1 })
	end
	return parts
end

return {
	["an empty line is clear"] = function()
		assert(check({}), "expected a clear line")
	end,
	["a visible part blocks, after one ray"] = function()
		local clear, casts = check({ { name = "wall", transparency = 0 } })
		assert(not clear, "expected a blocked line")
		assert(casts == 1, `expected 1 ray, got {casts}`)
	end,
	["a see-through part still blocks"] = function()
		assert(not check({ { name = "glass", transparency = 0.9 } }), "expected a blocked line")
	end,
	["invisible parts do not block"] = function()
		assert(check(invisible(3)), "expected a clear line")
	end,
	["a wall behind an invisible part blocks"] = function()
		local parts = invisible(1)
		table.insert(parts, { name = "wall", transparency = 0 })
		assert(not check(parts), "expected a blocked line")
	end,
	["a wall that the line starts or ends inside blocks"] = function()
		for _, direction in { "forward", "backward" } do
			local parts: { Part } = { { name = "wall", transparency = 0, hiddenFrom = direction } }
			assert(not check(parts), `expected a wall hidden from {direction} to block`)
		end
	end,
	["too many invisible parts count as blocked"] = function()
		assert(not check(invisible(4)), "expected a blocked line")
	end,
}
