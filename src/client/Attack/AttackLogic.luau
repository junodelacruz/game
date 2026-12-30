--!strict
-- Should a click attack, and which swing does it play? Plain values only. The server checks each attack again and
-- has the last word.

local AttackLogic = {}

export type Input = {
	mouseLocked: boolean, -- the combat camera is on and the mouse is locked to it, aiming or not
	inHand: unknown, -- the character's SwordInHand attribute
	drawn: unknown, -- the character's SwordDrawn attribute
	alive: boolean,
	typing: boolean,
	now: number,
	readyAt: number,
}

export type Clip = "stand" | "run"
export type StepKey = { time: number, distance: number }

function AttackLogic.canAttack(input: Input): boolean
	return input.mouseLocked
		and input.inHand == true
		and input.drawn == true
		and input.alive
		and not input.typing
		and input.now >= input.readyAt
end

-- The clip to show now, given the one already playing (nil at the click). A standing swing gives way to the running
-- one when the player moves off, or the lunge would slide. It never goes back: the step would start halfway.
function AttackLogic.clip(playing: Clip?, moving: boolean): Clip
	return if moving or playing == "run" then "run" else "stand"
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
