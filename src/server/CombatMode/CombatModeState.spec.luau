--!strict
local CombatModeState = require("./CombatModeState")

local DELAY = 3

local function update(state: CombatModeState.State, now: number): CombatModeState.State
	return CombatModeState.update(state, true, now, DELAY)
end

local function inArea(state: CombatModeState.State, inside: boolean, now: number): CombatModeState.State
	return update(CombatModeState.setSource(state, "area", inside), now)
end

return {
	["starts in noncombat"] = function()
		assert(not update(CombatModeState.new(), 0).inCombat, "expected noncombat")
	end,
	["enters combat at once"] = function()
		assert(inArea(CombatModeState.new(), true, 0).inCombat, "expected combat")
	end,
	["leaves only after the delay"] = function()
		local state = inArea(CombatModeState.new(), true, 0)
		state = inArea(state, false, 10)
		assert(update(state, 12.9).inCombat, "expected combat during the delay")
		assert(not update(state, 13).inCombat, "expected noncombat after the delay")
	end,
	["re-entering cancels the leave, and leaving again restarts it"] = function()
		local state = inArea(CombatModeState.new(), true, 0)
		state = inArea(state, false, 10)
		state = inArea(state, true, 12)
		assert(state.leaveAt == nil, "expected no pending leave")
		assert(update(state, 20).inCombat, "expected combat")
		state = inArea(state, false, 20)
		assert(update(state, 22.9).inCombat, "expected the full delay again")
		assert(not update(state, 23).inCombat, "expected noncombat")
	end,
	["stays in combat while any source is on"] = function()
		local state = CombatModeState.setSource(CombatModeState.new(), "quest", true)
		state = inArea(state, true, 0)
		state = inArea(state, false, 1)
		assert(update(state, 100).inCombat, "expected the quest to keep combat")
		state = update(CombatModeState.setSource(state, "quest", false), 100)
		assert(not update(state, 103).inCombat, "expected noncombat")
	end,
	["death ends combat and the pending leave"] = function()
		local state = inArea(CombatModeState.new(), true, 0)
		state = inArea(state, false, 10)
		state = CombatModeState.update(state, false, 11, DELAY)
		assert(not state.inCombat and state.leaveAt == nil, "expected a clean noncombat state")
		assert(not update(state, 11.1).inCombat, "expected noncombat after respawn outside")
	end,
	["respawning inside an area enters combat again"] = function()
		local state = inArea(CombatModeState.new(), true, 0)
		state = CombatModeState.reset(state)
		assert(update(state, 1).inCombat, "expected combat")
	end,
	["no change returns the same state"] = function()
		local state = inArea(CombatModeState.new(), true, 0)
		assert(inArea(state, true, 1) == state, "expected the same table")
		local leaving = inArea(state, false, 2)
		assert(update(leaving, 3) == leaving, "expected the same table")
	end,
}
