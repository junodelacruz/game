--!strict
local FacingLogic = require("./FacingLogic")

local function input(changes: { [string]: any }): FacingLogic.Input
	local result: { [string]: any } = { aiming = true, drawn = true, alive = true, seated = false }
	for key, value in changes do
		result[key] = value
	end
	return result :: any
end

local function expectTurn(current: number, target: number, maxStep: number, yaw: number)
	local got = FacingLogic.turn(current, target, maxStep)
	assert(math.abs((got - yaw + 180) % 360 - 180) < 1e-6, `{current} to {target}: got {got}`)
end

return {
	["faces the camera with the sword drawn and the mouse locked"] = function()
		assert(FacingLogic.faceCamera(input({})))
	end,
	["faces the way it moves otherwise"] = function()
		for _, changes in { { aiming = false }, { drawn = false }, { alive = false }, { seated = true } } do
			assert(not FacingLogic.faceCamera(input(changes)), "expected not to face the camera")
		end
		assert(not FacingLogic.faceCamera(input({ drawn = "true" })), "no sword yet")
	end,
	["turns no faster than the step"] = function()
		expectTurn(0, 90, 10, 10)
		expectTurn(0, -90, 10, -10)
	end,
	["stops at the target"] = function()
		expectTurn(0, 5, 10, 5)
	end,
	["goes the short way round"] = function()
		expectTurn(170, -170, 10, 180)
		expectTurn(10, 350, 30, -10)
		expectTurn(0, 725, 10, 5)
	end,
}
