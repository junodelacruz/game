--!strict
local OutlineSelection = require("./OutlineSelection")

type Candidate = OutlineSelection.Candidate<string>

-- 90 degrees on a square screen: the edge of the view is as far to the side as it is deep
local view = OutlineSelection.view(90, 100, 100, 0)

local function expect<T>(actual: T, expected: T, name: string)
	assert(actual == expected, `{name}: expected {tostring(expected)}, got {tostring(actual)}`)
end

local function at(key: string, right: number, up: number, depth: number, radius: number?): Candidate
	return { key = key, right = right, up = up, depth = depth, radius = radius or 1, distance = depth }
end

local function selected(candidates: { Candidate }, hovered: string?, budget: number): string
	return table.concat(OutlineSelection.select(candidates, view, hovered, budget), " ")
end

local near, middle, far = at("near", 0, 0, 10), at("middle", 0, 0, 20), at("far", 0, 0, 30)
local crowd = { far, near, middle }

return {
	["view: a wide screen shows more to the side"] = function()
		local wide = OutlineSelection.view(90, 200, 100, 0)
		expect(OutlineSelection.inView(at("a", 15, 0, 10), view), false, "square")
		expect(OutlineSelection.inView(at("a", 15, 0, 10), wide), true, "wide")
		expect(OutlineSelection.inView(at("a", 0, 15, 10), wide), false, "above a wide screen")
	end,
	["view: a screen without height does not divide by zero"] = function()
		local empty = OutlineSelection.view(90, 0, 0, 0)
		expect(OutlineSelection.inView(at("a", 0, 0, 10), empty), true, "in view")
	end,
	["inView: every side and behind the camera"] = function()
		expect(OutlineSelection.inView(at("a", 0, 0, 10), view), true, "center")
		expect(OutlineSelection.inView(at("a", 15, 0, 10), view), false, "right")
		expect(OutlineSelection.inView(at("a", -15, 0, 10), view), false, "left")
		expect(OutlineSelection.inView(at("a", 0, 15, 10), view), false, "above")
		expect(OutlineSelection.inView(at("a", 0, -15, 10), view), false, "below")
		expect(OutlineSelection.inView(at("a", 0, 0, -10), view), false, "behind")
	end,
	["inView: a large object counts when only its edge is visible"] = function()
		expect(OutlineSelection.inView(at("a", 15, 0, 10, 5), view), true, "large")
	end,
	["inView: a large object around the camera counts"] = function()
		expect(OutlineSelection.inView(at("a", 0, 0, -3, 5), view), true, "around")
	end,
	["inView: the margin reaches past the edge"] = function()
		local loose = OutlineSelection.view(90, 100, 100, 5)
		expect(OutlineSelection.inView(at("a", 15, 0, 10), loose), true, "within the margin")
	end,
	["select: nearest first, up to the budget"] = function()
		expect(selected(crowd, nil, 10), "near middle far", "all fit")
		expect(selected(crowd, nil, 2), "near middle", "two fit")
	end,
	["select: what is out of view does not use up the budget"] = function()
		expect(selected({ at("behind", 0, 0, -10), near, middle }, nil, 2), "near middle", "selected")
	end,
	["select: the hovered object always comes first, and once"] = function()
		expect(selected(crowd, "far", 2), "far near", "selected")
	end,
	["select: a hovered object needs no tag"] = function()
		expect(selected({ near }, "stranger", 5), "stranger near", "selected")
	end,
	["select: a budget of zero selects nothing"] = function()
		expect(selected(crowd, "near", 0), "", "selected")
	end,
	["assign: objects keep their outline when others come and go"] = function()
		local first = OutlineSelection.assign({} :: { [number]: string }, { "a", "b", "c" })
		local second = OutlineSelection.assign(first, { "d", "c", "b" })
		expect(second[2], "b", "kept")
		expect(second[3], "c", "kept")
		expect(second[1], "d", "reused")
	end,
	["assign: leaves outlines free when there are fewer objects"] = function()
		local assigned = OutlineSelection.assign({ "a", "b" }, { "b" })
		expect(assigned[1], nil, "free")
		expect(assigned[2], "b", "kept")
	end,
	["assign: never uses more outlines than objects at the peak"] = function()
		local assigned = OutlineSelection.assign({ "a", "b" }, { "c", "d" })
		expect(assigned[3], nil, "third")
	end,
}
