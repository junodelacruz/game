--!strict
local AttackConfig = require("../../shared/Config/Attack")
local SlashShape = require("./SlashShape")

local TIMING = { reveal = 0.1, hold = 0.1, fade = 0.2 }

local function ribbon(changes: { [string]: any }?): SlashShape.Ribbon
	local value: any = { from = 0, to = 1, fadeScale = 1 }
	for key, changed in changes or {} do
		value[key] = changed
	end
	return value
end

local function nodes(shape: SlashShape.Ribbon, time: number): { SlashShape.Node }
	return assert(SlashShape.nodes(shape, TIMING, time, 2, 0.6, 8), "expected something to show")
end

return {
	["the crescent is widest at its peak and pointed at both ends"] = function()
		assert(SlashShape.profile(0, 0.6) == 0 and SlashShape.profile(1, 0.6) == 0, "blunt end")
		assert(math.abs(SlashShape.profile(0.6, 0.6) - 1) < 1e-9, "not full at the peak")
		assert(SlashShape.profile(0.3, 0.6) < 1 and SlashShape.profile(0.8, 0.6) < 1, "wider than the peak")
	end,
	["the slash sweeps out in full by the end of the reveal"] = function()
		local previous = 0
		for _, time in { 0.02, 0.05, 0.08, 0.1 } do
			local tail, head = SlashShape.window(ribbon(), TIMING, time)
			assert(tail == 0 and head > previous, `at {time}: {tail} to {head}`)
			previous = head
		end
		assert(previous == 1, "not all there at the hit")
	end,
	["it holds, then wears away from where the swing began"] = function()
		local tail, head = SlashShape.window(ribbon(), TIMING, 0.19)
		assert(tail == 0 and head == 1, "changed during the hold")
		local later, stillHead = SlashShape.window(ribbon(), TIMING, 0.3)
		assert(later > 0 and later < 1 and stillHead == 1, "wore away wrongly")
	end,
	["nothing shows before the start or after the life"] = function()
		assert(SlashShape.nodes(ribbon(), TIMING, 0, 2, 0.6, 8) == nil, "at the start")
		assert(SlashShape.nodes(ribbon(), TIMING, 0.4, 2, 0.6, 8) == nil, "at the end")
		assert(SlashShape.nodes(ribbon(), TIMING, 5, 2, 0.6, 8) == nil, "long after")
	end,
	["every ribbon has pointed ends and no negative width"] = function()
		for time = 0.02, 0.38, 0.02 do
			local list = nodes(ribbon({ tears = { { joint = 4, at = 0.1 } } }), time)
			assert(#list == 9 and list[1].width == 0 and list[9].width == 0, `blunt at {time}`)
			for _, node in list do
				assert(node.width >= 0, `negative at {time}`)
			end
		end
	end,
	["neighbouring strands touch until the fade, then part"] = function()
		local outer, inner = ribbon({ from = 0, to = 0.5 }), ribbon({ from = 0.5, to = 1 })
		local function gap(time: number): number
			local a, b = nodes(outer, time)[5], nodes(inner, time)[5]
			return (b.offset - b.width / 2) - (a.offset + a.width / 2)
		end
		assert(math.abs(gap(0.15)) < 1e-9, "a gap during the hold")
		assert(gap(0.3) > 0.1, "no gap in the fade")
	end,
	["a tear breaks the ribbon across at its joint only"] = function()
		local torn = ribbon({ tears = { { joint = 4, at = 0.1 } } })
		assert(nodes(torn, 0.15)[5].width > 0, "torn before the fade")
		local late = nodes(torn, 0.3)
		assert(late[5].width == 0, "not torn")
		assert(late[4].width > 0 and late[6].width > 0, "torn elsewhere")
	end,
	["trail, start and stop limit the ribbon"] = function()
		local tail, head = SlashShape.window(ribbon({ trail = 0.4 }), TIMING, 0.15)
		assert(math.abs(tail - 0.6) < 1e-9 and head == 1, "trail")
		tail, head = SlashShape.window(ribbon({ start = 0.2, stop = 0.7 }), TIMING, 0.15)
		assert(tail == 0.2 and head == 0.7, "start and stop")
	end,
	["the longest life counts each ribbon's own hold and fade"] = function()
		local longest = SlashShape.longestLife({ ribbon({ hold = 0 }), ribbon({ fadeScale = 1.5 }) }, TIMING)
		assert(math.abs(longest - 0.5) < 1e-9, `{longest}`)
	end,
	["the scratch lies under the longest run near the ground"] = function()
		local first, last = SlashShape.contactRun({ 0.5, 3, 1, 0.2, -0.5, 4 }, 1)
		assert(first == 3 and last == 5, `{first} to {last}`)
		assert(SlashShape.contactRun({ 3, 0.5, 3, false }, 1) == nil, "one place is no line")
		assert(SlashShape.contactRun({ false, false }, 1) == nil, "no ground")
	end,
	["the scratch wears away from its start"] = function()
		assert(SlashShape.scratchWidth(0.5, 0) == 1, "not whole")
		assert(SlashShape.scratchWidth(0.25, 0.7) < SlashShape.scratchWidth(0.75, 0.7), "wrong end first")
		assert(SlashShape.scratchWidth(0.5, 1) == 0, "still there")
	end,
	["there is an attack for every hit to have a shape"] = function()
		assert(#AttackConfig.combo.hits == 4, "add the new attack to AttackVfx.slash.shapes")
	end,
}
