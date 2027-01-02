--!strict
local MomentumLogic = require("./MomentumLogic")

local SETTINGS = { startSpeed = 0.45, startTime = 0.25, stopTime = 0.2 }
local FRAME = 1 / 60

local function run(state: MomentumLogic.State, x: number, z: number, seconds: number): MomentumLogic.State
	for _ = 1, math.round(seconds / FRAME) do
		state = MomentumLogic.step(state, x, z, FRAME, SETTINGS)
	end
	return state
end

local function assertNear(actual: number, expected: number)
	assert(math.abs(actual - expected) < 1e-6, `got {actual}, expected {expected}`)
end

return {
	["moves on the first frame, at the start speed"] = function()
		local state = MomentumLogic.step(MomentumLogic.still, 0, -1, FRAME, SETTINGS)
		assertNear(state.share, 0.45)
		assertNear(state.z, -1)
	end,
	["reaches full speed in the start time and no more"] = function()
		assert(run(MomentumLogic.still, 1, 0, 0.2).share < 1, "still speeding up")
		assertNear(run(MomentumLogic.still, 1, 0, 0.25 + FRAME).share, 1)
		assertNear(run(MomentumLogic.still, 1, 0, 2).share, 1)
	end,
	["glides about two studs at 20 studs a second, the way it was going"] = function()
		local state: MomentumLogic.State = { share = 1, x = 0.6, z = 0.8 }
		local distance = 0
		while state.share > 0 do
			state = MomentumLogic.step(state, 0, 0, FRAME, SETTINGS)
			distance += state.share * 20 * FRAME
			assert(state.share == 0 or (state.x == 0.6 and state.z == 0.8), "keeps its direction")
		end
		assert(distance > 1.7 and distance < 2.1, `glided {distance}`)
	end,
	["a short tap glides for less"] = function()
		local tapped = run(MomentumLogic.still, 1, 0, 2 * FRAME)
		assert(run(tapped, 0, 0, 0.1 + FRAME).share == 0, "halted early")
	end,
	["a key pressed during the glide speeds up from there, in the new direction"] = function()
		local gliding = run({ share = 1, x = 1, z = 0 }, 0, 0, 0.05)
		local state = MomentumLogic.step(gliding, -1, 0, FRAME, SETTINGS)
		assert(state.share > gliding.share, "speeds up")
		assertNear(state.x, -1)
	end,
	["changing direction keeps the speed"] = function()
		assertNear(MomentumLogic.step({ share = 1, x = 1, z = 0 }, 0, 0.7, FRAME, SETTINGS).share, 1)
	end,
	["carries the speed it already had"] = function()
		local state = MomentumLogic.carry(0, -10, 20)
		assertNear(state.share, 0.5)
		assertNear(state.z, -1)
		assertNear(MomentumLogic.carry(40, 0, 20).share, 1)
		assertNear(MomentumLogic.carry(0, 0, 20).share, 0)
	end,
}
