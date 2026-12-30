--!strict
local ShakeLogic = require("./ShakeLogic")

local SHAKE = { pitch = 1, yaw = -0.5, roll = 0.2, life = 0.3 }
local FREQUENCY = 13

local function largest(from: number, to: number): number
	local most = 0
	for step = 0, 50 do
		local pitch = ShakeLogic.offset(SHAKE, from + (to - from) * step / 50, FREQUENCY)
		most = math.max(most, math.abs(pitch))
	end
	return most
end

return {
	["it starts and ends without a jump"] = function()
		for _, time in { 0, 0.3, 1 } do
			local pitch, yaw, roll = ShakeLogic.offset(SHAKE, time, FREQUENCY)
			assert(pitch == 0 and yaw == 0 and roll == 0, `not still at {time}`)
		end
	end,
	["the first push goes the way it is set"] = function()
		local pitch, yaw, roll = ShakeLogic.offset(SHAKE, 0.01, FREQUENCY)
		assert(pitch > 0 and yaw < 0 and roll > 0, "wrong way")
	end,
	["it never goes past its strength, and dies out"] = function()
		assert(largest(0, 0.3) <= 1, "too strong")
		assert(largest(0, 0.1) > 0.5, "hardly there")
		assert(largest(0.2, 0.3) < largest(0, 0.1) / 3, "does not die out")
	end,
}
