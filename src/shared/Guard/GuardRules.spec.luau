--!strict
local GuardRules = require("./GuardRules")

local WINDOW, HOLD, REARM = 0.2, 0.25, 0.5
local LATE = 0.1

local function raised(at: number): GuardRules.State
	return GuardRules.raise(GuardRules.new(), at, true, REARM)
end

local function expect(state: GuardRules.State, hitAt: number, outcome: GuardRules.Outcome?)
	local actual = GuardRules.judge(state, hitAt, WINDOW, LATE)
	assert(actual == outcome, `hit at {hitAt}: {actual}, expected {outcome}`)
end

return {
	["a guard that went up after its press counts the parry from the press"] = function()
		local late = GuardRules.raise(GuardRules.new(), 10.15, true, REARM, 10)
		expect(late, 10.19, "parry")
		expect(late, 10.21, "block")
		local lowered = GuardRules.lower(late, 10.16, 0.5)
		expect(lowered, 10.21, "block")
		local tooSoon = GuardRules.raise(lowered, 10.7, true, REARM)
		expect(tooSoon, 10.71, "parry")
	end,
	["a press just before the hit parries, an older one blocks"] = function()
		expect(raised(10), 10, "parry")
		expect(raised(10), 10.19, "parry")
		expect(raised(10), 10.21, "block")
		expect(raised(10), 30, "block")
	end,
	["a press as the blade arrives still parries, a later one does nothing"] = function()
		expect(raised(10), 9.99, "parry")
		expect(raised(10), 9.91, "parry")
		expect(raised(10), 9.89, nil)
	end,
	["a late press that could not parry does not block either"] = function()
		local held = GuardRules.raise(GuardRules.new(), 10, false, REARM)
		expect(held, 9.95, nil)
		local mashed = GuardRules.lower(raised(9.7), 9.8, 0)
		expect(GuardRules.raise(mashed, 10, true, REARM), 9.95, nil)
	end,
	["a blade is shown as guarded only within reach, in its arc and in front of the guard"] = function()
		local blade = {
			lookX = 0,
			lookZ = 1, -- the enemy faces back at the defender
			range = 7,
			halfAngle = 50,
			toX = 0,
			toZ = -5,
			defenderX = 0,
			defenderZ = -1,
		}
		local function meets(change: { [string]: number }): boolean
			local changed = table.clone(blade) :: any
			for key, value in change do
				changed[key] = value
			end
			return GuardRules.bladeMeets(changed, 90, 0.5)
		end
		assert(meets({}), "in front, in reach")
		assert(meets({ toZ = -7.4 }), "within the margin")
		assert(not meets({ toZ = -7.6 }), "out of reach")
		assert(not meets({ defenderZ = 1 }), "guarding the other way")
		assert(not meets({ lookZ = -1 }), "swinging the other way")
	end,
	["the server's answer to what was already shown is not shown again"] = function()
		local shown = { outcome = "parry", at = 10 }
		assert(GuardRules.isRepeat(shown, "parry", 10.3, 1), "the same")
		assert(not GuardRules.isRepeat(shown, "block", 10.3, 1), "a different answer must show")
		assert(not GuardRules.isRepeat(shown, "parry", 11.5, 1), "a later blow")
		assert(not GuardRules.isRepeat(nil, "parry", 10, 1), "nothing was shown")
	end,
	["a press long after the hit does nothing"] = function()
		expect(raised(10), 9.5, nil)
		expect(GuardRules.new(), 10, nil)
	end,
	["a lowered guard covers only the time it was up"] = function()
		local state = GuardRules.lower(raised(10), 11, HOLD)
		expect(state, 10.9, "block")
		expect(state, 11, nil)
	end,
	["a tap stays up long enough to parry"] = function()
		local state = GuardRules.lower(raised(10), 10.02, HOLD)
		expect(state, 10.15, "parry")
		expect(state, 10.25, nil)
	end,
	["being cut short has no minimum hold"] = function()
		expect(GuardRules.lower(raised(10), 10.05, 0), 10.1, nil)
	end,
	["mashing the key cannot parry"] = function()
		local state = GuardRules.lower(raised(10), 10.1, HOLD)
		state = GuardRules.raise(state, 10.4, true, REARM)
		expect(state, 10.45, "block")
		state = GuardRules.lower(state, 10.5, HOLD)
		state = GuardRules.raise(state, 10.8, true, REARM) -- 0.4 after the last press
		expect(state, 10.85, "block")
		state = GuardRules.lower(state, 10.9, HOLD)
		state = GuardRules.raise(state, 11.5, true, REARM)
		expect(state, 11.55, "parry")
	end,
	["a held key raising the guard again cannot parry, and does not count as a press"] = function()
		local state = GuardRules.lower(raised(10), 10.3, 0)
		state = GuardRules.raise(state, 11, false, REARM)
		expect(state, 11.05, "block")
		assert(state.pressedAt == 10, "the press time moved")
	end,
	["an earlier span still counts after the guard goes up again"] = function()
		local state = GuardRules.lower(raised(10), 10.3, 0)
		state = GuardRules.raise(state, 10.35, false, REARM)
		expect(state, 10.1, "parry")
		expect(state, 10.32, nil)
	end,
	["a press cannot be dated back into the span before it"] = function()
		local state = GuardRules.lower(raised(10), 10.3, 0)
		state = GuardRules.raise(state, 10.2, true, REARM)
		assert(state.spans[2].from == 10.3, "overlapping spans")
	end,
	["raising or lowering twice changes nothing"] = function()
		local state = raised(10)
		assert(GuardRules.raise(state, 11, true, REARM) == state, "raised twice")
		local lowered = GuardRules.lower(state, 11, HOLD)
		assert(GuardRules.lower(lowered, 12, HOLD) == lowered, "lowered twice")
	end,
	["only the last few spans are kept"] = function()
		local state = GuardRules.new()
		for index = 1, 10 do
			state = GuardRules.lower(GuardRules.raise(state, index, true, REARM), index + 0.3, 0)
		end
		assert(#state.spans == 4, `{#state.spans} spans`)
	end,
	["the guard covers the front, not the back"] = function()
		assert(GuardRules.covers(0, -1, 0, -5, 90), "ahead")
		assert(GuardRules.covers(0, -1, 5, 0, 90), "beside")
		assert(not GuardRules.covers(0, -1, 0, 5, 90), "behind")
		assert(not GuardRules.covers(0, -1, 5, -1, 45), "outside a narrow guard")
		assert(GuardRules.covers(0, -1, 0, 0, 90), "on the same spot")
	end,
}
