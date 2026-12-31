--!strict
local EnemyGuard = require("./EnemyGuard")

local RULES: EnemyGuard.Rules = {
	parryChance = 0.2,
	blockChance = 0.3,
	reaction = 0.1,
	holdTime = 0.9,
	cooldown = 1,
	parryWindow = 0.2,
	halfAngle = 70,
	range = 11,
	restAfterSwing = 0.4,
	max = 100,
	blockCost = 1.5,
	regen = 20,
	regenDelay = 2,
	breakStagger = 1.5,
	breakCooldown = 5,
}

-- Raised at 10 with this roll, so up from 10.1 to 11
local function raised(roll: number): EnemyGuard.State
	return EnemyGuard.react(EnemyGuard.new(RULES), 10, 10, RULES, function()
		return roll
	end)
end

return {
	["react: parries, blocks or does nothing by the roll"] = function()
		assert(raised(0).parry, "unexpected")
		local block = raised(0.3)
		assert(not block.parry and block.from == 10.1 and block.to == 11, "unexpected")
		assert(raised(0.5).to == nil, "unexpected")
	end,
	["react: not up before the reaction, and not before a flinch ends"] = function()
		local state = raised(0.3)
		assert(not EnemyGuard.isUp(state, 10.05) and EnemyGuard.isBusy(state, 10.05), "unexpected")
		assert(EnemyGuard.isUp(state, 10.1) and not EnemyGuard.isUp(state, 11), "unexpected")
		local late = EnemyGuard.react(EnemyGuard.new(RULES), 10, 10.4, RULES, function()
			return 0.3
		end)
		assert(late.from == 10.4, "unexpected")
	end,
	["react: it cannot go up again during its cooldown"] = function()
		local state = raised(0.3)
		local function again(now: number): EnemyGuard.State
			return EnemyGuard.react(state, now, now, RULES, function()
				return 0
			end)
		end
		assert(again(10.5) == state, "already up")
		assert(again(11.5) == state, "cooling down")
		assert(again(12) ~= state, "unexpected")
	end,
	["meet: a blow before the guard is up goes through"] = function()
		local state = raised(0)
		local after, outcome = EnemyGuard.meet(state, 10.05, 20, RULES)
		assert(after == state and outcome == nil, "unexpected")
	end,
	["meet: a meant parry only in its window, later blows are blocked"] = function()
		local _, parried = EnemyGuard.meet(raised(0), 10.2, 20, RULES)
		assert(parried == "parry", "unexpected")
		local after, blocked = EnemyGuard.meet(raised(0), 10.5, 20, RULES)
		assert(blocked == "block" and EnemyGuard.value(after, 10.5, RULES) == 70, "unexpected")
		local _, only = EnemyGuard.meet(raised(0.3), 10.2, 20, RULES)
		assert(only == "block", "it did not mean to parry")
	end,
	["meet: pressure empties the meter and breaks the guard, which then stays down"] = function()
		local state = raised(0.3)
		local outcomes = {}
		for index, damage in { 20, 20, 35 } do
			local after, outcome = EnemyGuard.meet(state, 10.1 + index * 0.1, damage, RULES)
			state = after
			table.insert(outcomes, outcome :: string)
		end
		assert(table.concat(outcomes, " ") == "block block break", table.concat(outcomes, " "))
		assert(not EnemyGuard.isBusy(state, 10.5), "unexpected")
		local again = EnemyGuard.react(state, 12, 12, RULES, function()
			return 0
		end)
		assert(again == state, "still broken")
		assert(EnemyGuard.value(state, 11, RULES) == 0 and EnemyGuard.value(state, 30, RULES) == 100, "unexpected")
	end,
	["lower: takes it down, and it cools down"] = function()
		local state = EnemyGuard.lower(raised(0.3), 10.3, RULES)
		assert(not EnemyGuard.isBusy(state, 10.3) and state.readyAt == 11.3, "unexpected")
		assert(EnemyGuard.lower(state, 10.4, RULES) == state, "unexpected")
	end,
	["covers: only from the front"] = function()
		assert(EnemyGuard.covers(0, -1, 0, -5, RULES))
		assert(EnemyGuard.covers(0, -1, 0, 0, RULES))
		assert(not EnemyGuard.covers(0, -1, 5, 0, RULES), "unexpected")
		assert(not EnemyGuard.covers(0, -1, 0, 5, RULES), "unexpected")
	end,
}
