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

local settings = { smoothTime = 0.18, maxRate = 720, actionRate = 1440, deadZone = 12 }
local FRAME = 1 / 60

-- The body's yaw after each frame with the camera held at target
local function run(target: number, frames: number, acting: boolean, moving: boolean): { number }
	local state, yaw, path = FacingLogic.rest(), 0, {}
	for _ = 1, frames do
		yaw, state = FacingLogic.follow(state, yaw, target, FRAME, acting, moving, settings)
		table.insert(path, yaw)
	end
	return path
end

return {
	["starts slowly, then eases into the camera's direction"] = function()
		local path = run(90, 90, false, false)
		assert(path[1] < 3, `jumped {path[1]} degrees on the first frame`)
		assert(path[6] < 45, "no delay")
		assert(math.abs(path[90] - 90) < 1, `ended at {path[90]}`)
		for index = 2, #path do
			assert(path[index] >= path[index - 1] - 1e-9 and path[index] <= 90 + 1e-9, "went back or past")
		end
		assert(path[90] - path[89] < path[20] - path[19], "did not ease out")
	end,
	["a standing body waits inside the dead zone and then goes all the way"] = function()
		assert(run(10, 30, false, false)[30] == 0, "moved inside the dead zone")
		assert(math.abs(run(20, 90, false, false)[90] - 20) < 1, "stopped short")
		assert(run(10, 90, false, true)[90] > 9, "moving ignores the dead zone")
	end,
	["never turns faster than maxRate"] = function()
		local previous = 0
		for _, yaw in run(179, 60, false, false) do
			assert((yaw - previous) / FRAME <= settings.maxRate + 1, "too fast")
			previous = yaw
		end
	end,
	["an attack or guard aims where the camera does at once"] = function()
		assert(run(10, 1, true, false)[1] == 10, "inside the dead zone")
		assert(run(45, 2, true, false)[2] == 45, "45 degrees takes more than two frames")
	end,
	["follows the short way round"] = function()
		local yaw = FacingLogic.follow(FacingLogic.rest(), 170, -170, FRAME, false, false, settings)
		assert(yaw > 170, "went the long way")
	end,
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
