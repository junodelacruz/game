--!strict
local GuardShape = require("./GuardShape")

return {
	["sparks start at the nearest place on the blade"] = function()
		assert(math.abs(GuardShape.alongBlade(0, 4, 0, 3, 2, 0, 0.15, 0.85) - 0.5) < 1e-9, "not the middle")
	end,
	["sparks do not start at the very ends of the blade"] = function()
		assert(GuardShape.alongBlade(0, 4, 0, 0, -2, 0, 0.15, 0.85) == 0.15, "below the base")
		assert(GuardShape.alongBlade(0, 4, 0, 0, 9, 0, 0.15, 0.85) == 0.85, "beyond the tip")
		assert(GuardShape.alongBlade(0, 0, 0, 1, 1, 1, 0.15, 0.85) == 0.15, "no blade")
	end,
	["drag slows a spark down"] = function()
		assert(GuardShape.travel(0.5, 0) == 0.5, "slowed without drag")
		assert(GuardShape.travel(0.5, 3) < 0.5, "not slowed")
		assert(GuardShape.travel(0.5, 3) > GuardShape.travel(0.2, 3), "went back")
	end,
	["a spark falls, bounces and never goes through the floor"] = function()
		assert(GuardShape.height(4, 0, 50, 0, 0, 0.4) == 4, "wrong start")
		assert(GuardShape.height(4, 0, 50, 0.2, 0, 0.4) == 3, "wrong fall")
		-- Lands at 0.4 s at 20 studs per second, and leaves at 8
		assert(math.abs(GuardShape.height(4, 0, 50, 0.5, 0, 0.4) - 0.55) < 1e-9, "no bounce")
		for step = 0, 40 do
			assert(GuardShape.height(4, 10, 50, step / 20, 0, 0.4) >= 0, "through the floor")
		end
	end,
	["a spark thins, breaks in two and ends at nothing"] = function()
		local early = GuardShape.widths(0.1)
		assert(early[3] > 0.9 and early[1] == 0 and early[5] == 0, "not whole")
		local late = GuardShape.widths(0.8)
		assert(late[3] == 0 and late[2] > 0 and late[4] > 0, "not broken")
		assert(late[4] < early[4], "did not thin")
		for _, width in GuardShape.widths(1) do
			assert(width == 0, "still there at the end")
		end
	end,
}
