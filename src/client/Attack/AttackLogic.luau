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

export type State = {
	last: Last?, -- the latest attack that started
	buffered: boolean, -- a click is waiting for the swing to allow the next attack
}

export type StepKey = { time: number, distance: number }

function AttackLogic.canAttack(input: Input): boolean
	return input.mouseLocked
		and input.inHand == true
		and input.drawn == true
		and input.alive
		and input.grounded
		and not input.typing
end

-- Call at a click, and every frame while one is waiting. Returns the step to start now, if any. A click that is too
-- soon is kept, however many there are, as one, except during the finisher: nothing chains from it, so a kept click
-- would start a new combo long after it was made. ready is canAttack's answer; without it a waiting click is dropped.
function AttackLogic.advance(
	state: State,
	clicked: boolean,
	ready: boolean,
	now: number,
	nextStep: NextStep,
	finisher: number -- the last step of the combo
): (State, number?)
	if not ready or not (clicked or state.buffered) then
		return { last = state.last, buffered = false }, nil
	end
	local step = nextStep(state.last, now)
	if not step then
		local last = state.last
		return { last = last, buffered = last ~= nil and last.step ~= finisher }, nil
	end
	return { last = { step = step, startedAt = now }, buffered = false }, step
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

-- Moving may cut a swing short once it is only returning to the idle: from chainAt, or the finisher's recoverAt. Not
-- while a click is waiting, because the swing is what starts it.
function AttackLogic.canRecover(
	elapsed: number,
	hit: { chainAt: number?, recoverAt: number? },
	moving: boolean,
	buffered: boolean
): boolean
	local from = hit.chainAt or hit.recoverAt
	return moving and not buffered and from ~= nil and elapsed >= from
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
