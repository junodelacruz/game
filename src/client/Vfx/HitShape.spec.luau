--!strict
local HitShape = require("./HitShape")

return {
	["a hit belongs to the latest swing in reach"] = function()
		local swings = { { at = 9.6, distance = 5 }, { at = 9.8, distance = 5 }, { at = 9.9, distance = 30 } }
		assert(HitShape.findSwing(swings, 10, 0.6, 9) == 2, "wrong swing")
	end,
	["a hit belongs to no swing that is too old or too far"] = function()
		assert(HitShape.findSwing({ { at = 9, distance = 5 } }, 10, 0.6, 9) == nil, "too old")
		assert(HitShape.findSwing({ { at = 9.9, distance = 10 } }, 10, 0.6, 9) == nil, "too far")
		assert(HitShape.findSwing({}, 10, 0.6, 9) == nil, "no swings")
	end,
	["a spike shoots out, then its near end follows until nothing is left"] = function()
		local start, stop = HitShape.spike(0.1)
		assert(start == 0 and stop > 0.5, "slow start")
		start, stop = HitShape.spike(0.6)
		assert(start > 0 and start < stop and stop == 1, "the near end did not follow")
		local _, _, width = HitShape.spike(1)
		assert(width == 0, "still there at the end")
	end,
	["an arc turns and shortens"] = function()
		local arc = { at = 10, span = 80 }
		local from, to = HitShape.arc(arc, 20, 0)
		assert(from == 10 and to == 90, "wrong at the start")
		from, to = HitShape.arc(arc, 20, 1)
		assert(math.abs((from + to) / 2 - 70) < 1e-9, "did not turn")
		assert(to - from < 40, "did not shorten")
	end,
	["an arc is pointed, whole at first and broken in the middle later"] = function()
		assert(HitShape.arcWidth(0, 0.1) == 0 and HitShape.arcWidth(1, 0.1) == 0, "blunt end")
		assert(HitShape.arcWidth(0.5, 0.1) > HitShape.arcWidth(0.2, 0.1), "broken too early")
		assert(HitShape.arcWidth(0.5, 0.8) == 0 and HitShape.arcWidth(0.25, 0.8) > 0, "not broken")
		assert(HitShape.arcWidth(0.25, 1) == 0, "still there at the end")
	end,
}
