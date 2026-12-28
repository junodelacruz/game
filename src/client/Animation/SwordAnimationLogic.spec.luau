--!strict
local SwordAnimationLogic = require("./SwordAnimationLogic")
local Config = require("../../shared/Config/Animation")

local function pick(drawn: unknown, state: string, speed: number, health: number): string?
	return SwordAnimationLogic.pick(drawn, state, speed, health, 0.75)
end

local function rate(speed: number, hipHeight: number): number
	local run = Config.swordRun
	return SwordAnimationLogic.runRate(speed, hipHeight, run.referenceSpeed, run.referenceRate, run.referenceHipHeight)
end

local function close(actual: number, expected: number)
	assert(math.abs(actual - expected) < 1e-6, `expected {expected}, got {actual}`)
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
	["runRate: matches Animate's run"] = function()
		close(rate(16, 2), 1.25)
		close(rate(32, 2), 2.5)
		close(rate(8, 2), 0.625)
		close(rate(16, 4), 0.625)
	end,
	["config: the sword animations are their own"] = function()
		for name, settings in { idle = Config.swordIdle, run = Config.swordRun } do
			assert(string.match(settings.id, "^rbxassetid://%d+$"), name)
			assert(settings.id ~= Config.slots.idle and settings.id ~= Config.slots.run, name)
		end
		assert(Config.swordIdle.id ~= Config.swordRun.id, "idle and run differ")
	end,
}
