--!strict
local SwordAnimationLogic = require("./SwordAnimationLogic")
local Config = require("../../shared/Config/Animation")

local function pick(drawn: unknown, state: string, speed: number, health: number): string?
	return SwordAnimationLogic.pick(drawn, state, speed, health, 0.75)
end

local function rate(speed: number, hipHeight: number): number
	local run = Config.swordMove
	return SwordAnimationLogic.runRate(speed, hipHeight, run.referenceSpeed, run.referenceRate, run.referenceHipHeight)
end

local function close(actual: number, expected: number)
	assert(math.abs(actual - expected) < 1e-6, `expected {expected}, got {actual}`)
end

local LENGTHS = Config.swordMove.lengths

local function checkDirection(moveX: number, moveZ: number, lookX: number, lookZ: number, x: number, y: number)
	local actualX, actualY = SwordAnimationLogic.direction(moveX, moveZ, lookX, lookZ)
	close(assert(actualX, "expected a direction"), x)
	close(assert(actualY, "expected a direction"), y)
end

local GROUNDED = { "Running", "RunningNoPhysics", "Landed" }

return {
	["pick: idle when standing with the sword drawn"] = function()
		for _, state in GROUNDED do
			assert(pick(true, state, 0, 100) == "idle", state)
		end
		assert(pick(true, "Running", 0.75, 100) == "idle", "at the threshold")
	end,
	["pick: run when moving with the sword drawn"] = function()
		for _, state in GROUNDED do
			assert(pick(true, state, 16, 100) == "run", state)
		end
		assert(pick(true, "Running", 0.76, 100) == "run", "just over the threshold")
	end,
	["pick: nothing with the sword sheathed or missing"] = function()
		for _, speed in { 0, 16 } do
			assert(pick(false, "Running", speed, 100) == nil, "sheathed")
			assert(pick(nil, "Running", speed, 100) == nil, "no sword")
		end
	end,
	["pick: nothing in the air, seated or climbing"] = function()
		for _, state in { "Jumping", "Freefall", "Seated", "Climbing", "Swimming", "Dead" } do
			assert(pick(true, state, 0, 100) == nil, state)
			assert(pick(true, state, 16, 100) == nil, state)
		end
	end,
	["pick: nothing when dead"] = function()
		assert(pick(true, "Running", 0, 0) == nil, "standing")
		assert(pick(true, "Running", 16, 0) == nil, "moving")
	end,
	["transition: draws and sheathes on a change"] = function()
		assert(SwordAnimationLogic.transition(false, true, 100, nil, 0, 0) == "draw", "draw")
		assert(SwordAnimationLogic.transition(true, false, 100, nil, 0, 0) == "sheathe", "sheathe")
	end,
	["transition: nothing for a new sword, no change or death"] = function()
		assert(SwordAnimationLogic.transition(nil, false, 100, nil, 0, 0) == nil, "spawn")
		assert(SwordAnimationLogic.transition(true, nil, 100, nil, 0, 0) == nil, "sword gone")
		assert(SwordAnimationLogic.transition(true, true, 100, nil, 0, 0) == nil, "no change")
		assert(SwordAnimationLogic.transition(true, false, 0, nil, 0, 0) == nil, "dead")
	end,
	["transition: turning back before the swap plays nothing"] = function()
		assert(SwordAnimationLogic.transition(true, false, 100, "draw", 0.1, 0.23) == nil, "draw cancelled")
		assert(SwordAnimationLogic.transition(false, true, 100, "sheathe", 0.3, 0.47) == nil, "sheathe cancelled")
	end,
	["transition: turning back after the swap plays the other clip"] = function()
		assert(SwordAnimationLogic.transition(true, false, 100, "draw", 0.3, 0.23) == "sheathe", "sheathe")
		assert(SwordAnimationLogic.transition(false, true, 100, "sheathe", 0.5, 0.47) == "draw", "draw")
	end,
	["runRate: matches Animate's run"] = function()
		close(rate(16, 2), 1.25)
		close(rate(32, 2), 2.5)
		close(rate(8, 2), 0.625)
		close(rate(16, 4), 0.625)
	end,
	["direction: one clip for each straight direction"] = function()
		-- Looking along -Z, so +X is to the right
		checkDirection(0, -1, 0, -1, 0, 1)
		checkDirection(0, 1, 0, -1, 0, -1)
		checkDirection(-1, 0, 0, -1, -1, 0)
		checkDirection(1, 0, 0, -1, 1, 0)
	end,
	["direction: an even mix of two on the diagonals"] = function()
		checkDirection(1, -1, 0, -1, 0.5, 0.5)
		checkDirection(-1, -1, 0, -1, -0.5, 0.5)
		checkDirection(1, 1, 0, -1, 0.5, -0.5)
		checkDirection(-1, 1, 0, -1, -0.5, -0.5)
	end,
	["direction: relative to where the character looks"] = function()
		-- Looking along +X, so +Z is to the right
		checkDirection(1, 0, 1, 0, 0, 1)
		checkDirection(0, 1, 1, 0, 1, 0)
		checkDirection(0, -1, 1, 0, -1, 0)
		checkDirection(-1, 0, 1, 0, 0, -1)
	end,
	["direction: speed does not matter, standing still has none"] = function()
		checkDirection(0.85, 0, 0, -1, 1, 0)
		checkDirection(0, 0.7, 0, -1, 0, -1)
		assert(SwordAnimationLogic.direction(0, 0, 0, -1) == nil, "standing")
	end,
	["approach: stops at the target"] = function()
		close(SwordAnimationLogic.approach(0, 1, 0.25), 0.25)
		close(SwordAnimationLogic.approach(0, -1, 0.25), -0.25)
		close(SwordAnimationLogic.approach(0.9, 1, 0.25), 1)
	end,
	["strideRate: each clip alone, and the average when mixed"] = function()
		close(SwordAnimationLogic.strideRate(0, 1, LENGTHS), 1 / LENGTHS.run)
		close(SwordAnimationLogic.strideRate(0, -1, LENGTHS), 1 / LENGTHS.back)
		close(SwordAnimationLogic.strideRate(-1, 0, LENGTHS), 1 / LENGTHS.left)
		close(SwordAnimationLogic.strideRate(1, 0, LENGTHS), 1 / LENGTHS.right)
		close(SwordAnimationLogic.strideRate(0.5, 0.5, LENGTHS), 2 / (LENGTHS.run + LENGTHS.right))
		local total = LENGTHS.run + LENGTHS.back + LENGTHS.left + LENGTHS.right
		close(SwordAnimationLogic.strideRate(0, 0, LENGTHS), 4 / total)
	end,
	["catchUpSpeed: reaches the wanted point in one frame, going forward"] = function()
		for _, case in { { 0.2, 0.7 }, { 0.7, 0.2 } } do
			local speed = assert(SwordAnimationLogic.catchUpSpeed(case[1], case[2], 1.25, 1 / 60, 0.03), "needed")
			assert(speed > 0, "forward")
			close((case[1] + speed * 1.25 / 60) % 1, case[2])
		end
	end,
	["catchUpSpeed: nothing when close, also across the end of the stride"] = function()
		assert(SwordAnimationLogic.catchUpSpeed(0.5, 0.52, 1, 1 / 60, 0.03) == nil, "ahead")
		assert(SwordAnimationLogic.catchUpSpeed(0.99, 0.01, 1, 1 / 60, 0.03) == nil, "across the end")
		assert(SwordAnimationLogic.catchUpSpeed(0.01, 0.99, 1, 1 / 60, 0.03) == nil, "just past it")
		assert(SwordAnimationLogic.catchUpSpeed(0, 0.5, 1, 0, 0.03) == nil, "no time passes")
	end,
	["config: the sword animations are their own"] = function()
		local seen = { [Config.slots.idle] = "the idle", [Config.slots.run] = "the run" }
		for name, id in { idle = Config.swordIdle.id, move = Config.swordMove.id } do
			assert(string.match(id, "^rbxassetid://%d+$"), `{name} has no published id`)
			assert(not seen[id], `{name} is the same as {seen[id]}`)
			seen[id] = name
		end
	end,
}
