--!strict
local StepLogic = require("./StepLogic")

local SETTINGS = { lift = 0.5, land = 0.4, minSpeed = 8 }

-- The number of landings over a list of heights
local function landings(heights: { number }, speed: number): number
	local lifted, count = false, 0
	for _, height in heights do
		local landed
		lifted, landed = StepLogic.update(lifted, height, speed, SETTINGS)
		if landed then
			count += 1
		end
	end
	return count
end

return {
	["each step lands once"] = function()
		assert(landings({ 0.24, 0.7, 1.08, 0.6, 0.35, 0.24, 0.24, 0.7, 1, 0.4, 0.24 }, 20) == 2, "expected 2")
	end,
	["a strafing step, which is low, lands too"] = function()
		assert(landings({ 0.02, 0.37, 0.57, 0.41, 0.2, 0 }, 17) == 1, "expected 1")
	end,
	["a planted foot that shakes does not land again"] = function()
		assert(landings({ 1, 0.35, 0.42, 0.35, 0.45, 0.39 }, 20) == 1, "expected 1")
	end,
	["a foot that starts on the ground has not landed"] = function()
		assert(landings({ 0.24, 0.24, 0.3 }, 20) == 0, "expected 0")
	end,
	["no dust when slow, and none saved up for later"] = function()
		assert(landings({ 1, 0.3 }, 2) == 0, "dust while slow")
		local lifted = StepLogic.update(true, 0.3, 2, SETTINGS)
		local _, landed = StepLogic.update(lifted, 0.3, 20, SETTINGS)
		assert(not landed, "landed late")
	end,
}
