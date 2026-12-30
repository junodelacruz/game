--!strict
local AttackConfig = require("../Config/Attack")
local ComboRules = require("./ComboRules")

local COMBO: ComboRules.Combo = {
	hits = {
		{ duration = 0.8, chainAt = 0.5 },
		{ duration = 0.8, chainAt = 0.5 },
		{ duration = 1 },
	},
	resetDelay = 0.4,
}
local SLACK = { early = 0.1, late = 0.15 }

-- The step a click starts, this long after the given step started
local function nextAfter(step: number, elapsed: number): number?
	return ComboRules.next({ step = step, startedAt = 10 }, 10 + elapsed, COMBO)
end

local function allowsAfter(last: number, elapsed: number, step: unknown): boolean
	return ComboRules.allows({ step = last, startedAt = 10 }, step, 10 + elapsed, COMBO, SLACK)
end

return {
	["the first attack is step 1"] = function()
		assert(ComboRules.next(nil, 10, COMBO) == 1, "expected step 1")
		assert(ComboRules.allows(nil, 1, 10, COMBO, SLACK), "expected step 1 to be allowed")
		assert(not ComboRules.allows(nil, 2, 10, COMBO, SLACK), "a combo cannot start at step 2")
	end,
	["nothing starts before the chain opens"] = function()
		assert(nextAfter(1, 0.45) == nil, "too soon")
	end,
	["chains until the reset"] = function()
		assert(nextAfter(1, 0.55) == 2, "during the swing")
		assert(nextAfter(2, 1.15) == 3, "in the pause after it")
	end,
	["restarts after the reset"] = function()
		assert(nextAfter(1, 1.25) == 1, "expected step 1")
	end,
	["the last attack plays out, then the combo restarts"] = function()
		assert(nextAfter(3, 0.95) == nil, "the finisher cannot be cut short")
		assert(nextAfter(3, 1.05) == 1, "expected step 1")
	end,
	["the server allows a little early and late"] = function()
		assert(allowsAfter(1, 0.45, 2), "within the early slack")
		assert(not allowsAfter(1, 0.35, 2), "too early")
		assert(allowsAfter(1, 1.3, 2), "within the late slack")
		assert(not allowsAfter(1, 1.4, 2), "too late")
	end,
	["restarting waits for the whole swing"] = function()
		assert(not allowsAfter(1, 0.55, 1), "step 1 again must not use the chain's timing")
		assert(allowsAfter(1, 0.75, 1), "within the early slack")
		assert(not allowsAfter(3, 0.85, 1), "the finisher is longer")
	end,
	["the server refuses steps out of order"] = function()
		assert(not allowsAfter(1, 0.9, 3), "skipped a step")
		assert(not allowsAfter(2, 0.9, 2), "repeated a step")
		assert(not allowsAfter(3, 0.9, 4), "past the end")
	end,
	["the server refuses anything that is not a step"] = function()
		for _, value in { 0, -1, 1.5, 0 / 0, math.huge, "2", true, {} } :: { any } do
			assert(not allowsAfter(1, 0.9, value), `allowed {value}`)
		end
		assert(not allowsAfter(1, 0.9, nil), "allowed nil")
	end,
	["config: every attack lands before the next can start"] = function()
		local hits = AttackConfig.combo.hits
		for step, hit in hits do
			assert(hit.hitTime < hit.duration, `step {step} lands after it ends`)
			if step == #hits then
				assert(hit.chainAt == nil, "the last step chains into nothing")
			else
				local chainAt = assert(hit.chainAt, `step {step} does not chain`)
				-- A new attack replaces the pending hit, so an early request would cancel it
				assert(hit.hitTime < chainAt - AttackConfig.cooldownSlack, `step {step} can be cut before it lands`)
				assert(chainAt <= hit.duration, `step {step} chains after it ends`)
			end
		end
	end,
	-- Until the server and client read the combo, the single attack still uses its own values
	["config: step 1 is the current attack"] = function()
		local first = AttackConfig.combo.hits[1]
		assert(first.duration == AttackConfig.duration, "duration differs")
		assert(first.hitTime == AttackConfig.hitTime, "hitTime differs")
		assert(first.damage == AttackConfig.damage, "damage differs")
	end,
}
