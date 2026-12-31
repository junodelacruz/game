--!strict
-- When a click attacks, which attack of the combo it is, and how far its step has gone. Plain values only. The server
-- checks each attack again and has the last word.

local AttackLogic = {}

export type Input = {
	mouseLocked: boolean, -- the combat camera is on and the mouse is locked to it, aiming or not
	inHand: unknown, -- the character's SwordInHand attribute
	drawn: unknown, -- the character's SwordDrawn attribute
	alive: boolean,
	grounded: boolean,
	typing: boolean,
}

export type Last = { step: number, startedAt: number }
-- ComboRules.next with the config filled in, passed in as in the server's AttackState
export type NextStep = (last: Last?, now: number) -> number?

export type StepKey = { time: number, distance: number }

function AttackLogic.canAttack(input: Input): boolean
	return input.mouseLocked
		and input.inHand == true
		and input.drawn == true
		and input.alive
		and input.grounded
		and not input.typing
end

-- What a click that the character's state allows does now: start the step returned, wait, or be dropped. A click
-- that is too soon for the combo waits, except after the finisher: nothing chains from it, so a kept click would
-- start a new combo long after it was made. ready is canAttack's answer.
function AttackLogic.decide(
	ready: boolean,
	last: Last?,
	now: number,
	nextStep: NextStep,
	finisher: number -- the last step of the combo
): ("start" | "wait" | "drop", number?)
	if not ready then
		return "drop", nil
	end
	local step = nextStep(last, now)
	if step then
		return "start", step
	end
	return if last and last.step ~= finisher then "wait" else "drop", nil
end

-- How long the clip fades in. Attacks 2 to 4 start in the pose the last one holds at chainAt, so at a late click, with
-- the last swing on its way back to the idle, a short fade would snap the sword across.
function AttackLogic.fadeInTime(
	step: number,
	sinceLast: number, -- seconds since the last attack started
	last: { duration: number, chainAt: number? }?, -- the last attack
	short: number,
	late: number
): number
	if step == 1 or not last or not last.chainAt then
		return short
	end
	local back = math.clamp((sinceLast - last.chainAt) / (last.duration - last.chainAt), 0, 1)
	return short + (late - short) * back
end

-- How far forward the step has carried the character by a time, eased between the keys
function AttackLogic.stepDistance(keys: { StepKey }, time: number): number
	local previous = keys[1]
	if time <= previous.time then
		return previous.distance
	end
	for index = 2, #keys do
		local key = keys[index]
		if time < key.time then
			local t = (time - previous.time) / (key.time - previous.time)
			return previous.distance + (key.distance - previous.distance) * t * t * (3 - 2 * t)
		end
		previous = key
	end
	return previous.distance
end

return AttackLogic
