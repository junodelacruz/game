--!strict
local MoveLogic = require("./MoveLogic")

local settings: MoveLogic.Settings = {
	arriveRadius = 2,
	refreshInterval = 6,
	stallTime = 1.5,
	stallDistance = 1,
}

local function expect<T>(actual: T, expected: T, name: string)
	assert(actual == expected, `{name}: expected {tostring(expected)}, got {tostring(actual)}`)
end

return {
	["distance: measured on the ground plane"] = function()
		expect(MoveLogic.distance(1, 1, 4, 5), 5, "distance")
	end,
	["step: arrives inside the radius"] = function()
		local move = MoveLogic.start(0, 0, 20, 0)
		expect(MoveLogic.step(move, 2, 1, false, settings), "arrived", "action")
	end,
	["step: keeps walking while getting closer"] = function()
		local move = MoveLogic.start(0, 0, 100, 0)
		for second = 1, 5 do
			expect(MoveLogic.step(move, 100 - second * 16, second, false, settings), "continue", "action")
		end
	end,
	["step: refreshes before the 8 second timeout, once per interval"] = function()
		local move = MoveLogic.start(0, 0, 200, 0)
		local refreshedAt: { number } = {}
		for second = 1, 13 do
			if MoveLogic.step(move, 200 - second * 10, second, false, settings) == "refresh" then
				table.insert(refreshedAt, second)
			end
		end
		expect(table.concat(refreshedAt, ","), "6,12", "refresh times")
	end,
	["step: gives up when no closer for the stall time"] = function()
		local move = MoveLogic.start(0, 0, 20, 0)
		expect(MoveLogic.step(move, 20, 1, false, settings), "continue", "before")
		expect(MoveLogic.step(move, 20, 1.5, false, settings), "stalled", "after")
	end,
	["step: tiny improvements do not count as progress"] = function()
		local move = MoveLogic.start(0, 0, 20, 0)
		expect(MoveLogic.step(move, 19.5, 1.6, false, settings), "stalled", "action")
	end,
	["step: holding never stalls or arrives"] = function()
		local move = MoveLogic.start(0, 0, 20, 0)
		expect(MoveLogic.step(move, 20, 5, true, settings), "continue", "stuck")
		expect(MoveLogic.step(move, 1, 5.5, true, settings), "continue", "close")
	end,
	["step: holding still refreshes"] = function()
		local move = MoveLogic.start(0, 0, 20, 0)
		expect(MoveLogic.step(move, 20, 6, true, settings), "refresh", "action")
	end,
	["step: stall timer starts over on release"] = function()
		local move = MoveLogic.start(0, 0, 20, 0)
		MoveLogic.step(move, 20, 5, true, settings)
		expect(MoveLogic.step(move, 20, 6, false, settings), "refresh", "one second later")
		expect(MoveLogic.step(move, 20, 6.5, false, settings), "stalled", "after stall time")
	end,
	["ui: buttons block even when invisible"] = function()
		expect(MoveLogic.blocksClick(true, 1, 1), true, "blocks")
	end,
	["ui: visible panels and content block"] = function()
		expect(MoveLogic.blocksClick(false, 0.5, 1), true, "background")
		expect(MoveLogic.blocksClick(false, 1, 0), true, "content")
	end,
	["ui: invisible layout frames do not block"] = function()
		expect(MoveLogic.blocksClick(false, 1, 1), false, "blocks")
	end,
}
