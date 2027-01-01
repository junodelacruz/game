--!strict
local CombatConfig = require("../Config/Combat")
local AttackConfig = require("../Config/Attack")
local DodgeConfig = require("../Config/Dodge")
local ActionState = require("./ActionState")

local cancels = CombatConfig.cancels :: ActionState.Cancels
local buffer: ActionState.Buffer = { attack = 0.6, dodge = 0.2, guard = 0.2 }

local HIT = { duration = 0.9, hitTime = 0.3, chainAt = 0.5 }
local FINISHER = { duration = 1.1, hitTime = 0.4, recoverAt = 0.7 }

local function attacking(hit: ActionState.Hit, now: number): ActionState.State
	return ActionState.startAttack(ActionState.new(), hit, now)
end

local function ready(state: ActionState.State, now: number): ActionState.Action?
	return ActionState.ready(state, now, cancels, buffer)
end

return {
	["an attack goes from windup to strike to recovery to idle"] = function()
		local state = attacking(HIT, 10)
		for time, expected in { [10] = "windup", [10.3] = "strike", [10.5] = "recovery", [10.9] = "idle" } do
			local actual = ActionState.phase(state, time)
			assert(actual == expected, `{time}: {actual}, expected {expected}`)
		end
	end,
	["a guard lasts until it is finished, and an attack or a dodge may cut it"] = function()
		local state = ActionState.startGuard(ActionState.new(), 10)
		assert(ActionState.phase(state, 100) == "guard", "the guard ended by itself")
		assert(ActionState.allows(state, "attack", 11, cancels), "no counter attack")
		assert(ActionState.allows(state, "dodge", 11, cancels), "no dodge")
		assert(not ActionState.allows(state, "move", 11, cancels), "moved while guarding")
		assert(ActionState.phase(ActionState.finish(state, 10), 11) == "idle", "still guarding")
	end,
	["a guard may cut a swing's recovery, not its windup or strike"] = function()
		local state = attacking(HIT, 10)
		assert(not ActionState.allows(state, "guard", 10.1, cancels), "guarded in the windup")
		assert(not ActionState.allows(state, "guard", 10.4, cancels), "guarded in the strike")
		assert(ActionState.allows(state, "guard", 10.6, cancels), "no guard in the recovery")
	end,
	["a charge lasts until it is finished, and a dodge or the guard may cut it"] = function()
		local state = ActionState.startCharge(attacking(HIT, 10), 10.2)
		assert(ActionState.phase(state, 100) == "charge", "the charge ended by itself")
		assert(ActionState.isAttacking(state, 11), "free to walk")
		assert(ActionState.allows(state, "dodge", 11, cancels), "no dodge")
		assert(ActionState.allows(state, "guard", 11, cancels), "no guard")
		assert(not ActionState.allows(state, "move", 11, cancels), "moved while charging")
		assert(not ActionState.allows(state, "attack", 11, cancels), "attacked while charging")
		assert(ActionState.press(state, "attack", 11) == state, "a click was kept")
		assert(ActionState.finish(state, 10) == state, "the swing's cleanup ended it")
	end,
	["a roll is one phase until it ends"] = function()
		local state = ActionState.startRoll(ActionState.new(), 0.5, 10)
		assert(ActionState.phase(state, 10.4) == "roll", "expected a roll")
		assert(ActionState.phase(state, 10.5) == "idle", "expected idle")
	end,
	["a dodge interrupts any part of a swing, but not a roll"] = function()
		local state = attacking(HIT, 10)
		for _, time in { 10, 10.3, 10.6 } do
			assert(ActionState.allows(state, "dodge", time, cancels), `no dodge at {time}`)
		end
		local rolling = ActionState.startRoll(state, 0.5, 10.6)
		for _, interrupt in { "attack", "dodge", "move" } do
			assert(not ActionState.allows(rolling, interrupt :: ActionState.Interrupt, 10.7, cancels), interrupt)
		end
	end,
	["an attack and moving wait for the recovery"] = function()
		local state = attacking(HIT, 10)
		for _, interrupt in { "attack", "move" } do
			local action = interrupt :: ActionState.Interrupt
			assert(not ActionState.allows(state, action, 10.4, cancels), `{interrupt} cut the swing`)
			assert(ActionState.allows(state, action, 10.5, cancels), `{interrupt} refused in recovery`)
		end
	end,
	["an early press starts when the table allows it"] = function()
		local state = ActionState.press(attacking(HIT, 10), "attack", 10.1)
		assert(ready(state, 10.3) == nil, "too soon")
		assert(ready(state, 10.5) == "attack", "forgotten")
	end,
	["a press is forgotten after its buffer time"] = function()
		local state = ActionState.press(ActionState.new(), "dodge", 10)
		assert(ready(state, 10.19) == "dodge", "too short")
		assert(ready(state, 10.21) == nil, "kept too long")
	end,
	["only the latest press is remembered"] = function()
		local state = ActionState.press(ActionState.new(), "attack", 10)
		state = ActionState.press(state, "dodge", 10.1)
		assert(ready(state, 10.1) == "dodge", "expected the dodge")
		assert(ActionState.ready(state, 10.4, cancels, buffer) == nil, "the older click came back")
	end,
	["a click during the finisher is not kept"] = function()
		local state = attacking(FINISHER, 10)
		assert(ActionState.press(state, "attack", 10.8) == state, "the click was kept")
		assert(ActionState.press(state, "dodge", 10.8) ~= state, "the dodge was lost")
		assert(ActionState.press(state, "attack", 11.2) ~= state, "a click after it was lost")
	end,
	["a tried press is kept only while it may still start"] = function()
		local state = ActionState.press(ActionState.new(), "dodge", 10)
		assert(ActionState.resolve(state, "wait") == state, "expected it to wait")
		for _, verdict in { "start", "drop" } do
			local after = ActionState.resolve(state, verdict :: ActionState.Verdict)
			assert(ready(after, 10) == nil, `kept after {verdict}`)
		end
	end,
	["only the action that started at that time is finished"] = function()
		local state = ActionState.startRoll(ActionState.new(), 0.5, 10)
		local swinging = ActionState.startAttack(state, HIT, 10.5)
		assert(ActionState.finish(swinging, 10) == swinging, "a late cleanup ended the swing")
		assert(ActionState.phase(ActionState.finish(swinging, 10.5), 10.6) == "idle", "not finished")
	end,
	["config: the table covers every phase and interrupt"] = function()
		for _, phase in { "idle", "windup", "strike", "recovery", "charge", "roll", "guard", "stagger" } do
			local row = (CombatConfig.cancels :: any)[phase]
			assert(row, `no row for {phase}`)
			for _, interrupt in { "attack", "dodge", "move" } do
				assert(type(row[interrupt]) == "boolean", `{phase} does not say about {interrupt}`)
			end
		end
	end,
	["config: an early click lasts until the swing or roll ends"] = function()
		for number, hit in AttackConfig.combo.hits do
			local chainAt: number? = (hit :: any).chainAt
			assert(not chainAt or chainAt <= CombatConfig.buffer.attack, `attack {number} outlasts a click`)
		end
		assert(DodgeConfig.duration <= CombatConfig.buffer.attack, "the roll outlasts a click")
	end,
	["a stagger, a swing, a roll and a guard are all busy"] = function()
		local staggered = ActionState.startStagger(ActionState.new(), 0.8, 10)
		assert(ActionState.isBusy(staggered, 10.5), "free while staggered")
		assert(not ActionState.isBusy(staggered, 10.8), "busy after the stagger")
		assert(ActionState.isBusy(attacking(HIT, 10), 10.1), "free while swinging")
		assert(ActionState.isBusy(ActionState.startRoll(ActionState.new(), 0.5, 10), 10.1), "free while rolling")
		assert(ActionState.isBusy(ActionState.startGuard(ActionState.new(), 10), 11), "free while guarding")
	end,
	["a parried blow locks attacks only, and ends the swing"] = function()
		local hit = { duration = 1, hitTime = 0.3, chainAt = 0.5 }
		local state = ActionState.lockAttack(ActionState.startAttack(ActionState.new(), hit, 10), 0.8, 10.3)
		assert(ActionState.phase(state, 10.4) == "idle", "still swinging")
		assert(not ActionState.allows(state, "attack", 10.4, cancels), "can attack")
		assert(ActionState.allows(state, "dodge", 10.4, cancels), "cannot roll")
		assert(ActionState.allows(state, "guard", 10.4, cancels), "cannot guard")
		assert(ActionState.allows(state, "move", 10.4, cancels), "cannot move")
		local rolled = ActionState.startRoll(state, 0.3, 10.4)
		assert(not ActionState.allows(rolled, "attack", 10.9, cancels), "a roll lifted the lock")
		assert(ActionState.allows(rolled, "attack", 11.2, cancels), "locked too long")
	end,
	["a stagger lets nothing through until it is over"] = function()
		local state = ActionState.startStagger(ActionState.new(), 0.8, 10)
		for _, interrupt in { "attack", "dodge", "guard", "move" } do
			assert(not ActionState.allows(state, interrupt :: any, 10.5, CombatConfig.cancels), `{interrupt} allowed`)
		end
		assert(ActionState.phase(state, 10.8) == "idle", "did not end")
	end,
	["a shorter stagger does not cut a longer one short"] = function()
		local state = ActionState.startStagger(ActionState.new(), 1.5, 10)
		state = ActionState.startStagger(state, 0.5, 10.2)
		assert(ActionState.phase(state, 11.4) == "stagger", "cut short")
		assert(ActionState.phase(state, 11.5) == "idle", "did not end")
	end,
}
