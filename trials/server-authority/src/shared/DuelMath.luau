--!strict
-- The duel's movement as numbers over time, the same in both approaches. Plain values only.

local DuelMath = {}

export type Roll = { distance: number, duration: number, startSpeed: number }
export type Step = { distance: number, from: number, to: number }

-- Odd swings are light, even ones heavy
function DuelMath.hitTime(swing: number, light: number, heavy: number): number
	return if swing % 2 == 1 then light else heavy
end

-- Studs per second this long into the roll, or nil when it is not going on. The game's DodgeRules.speed.
function DuelMath.rollSpeed(elapsed: number, roll: Roll): number?
	if elapsed < 0 or elapsed >= roll.duration then
		return nil
	end
	local share = roll.startSpeed + (2 - 2 * roll.startSpeed) * (elapsed / roll.duration)
	return roll.distance / roll.duration * share
end

-- How far the attack's step has moved the attacker by now
function DuelMath.stepped(elapsed: number, step: Step): number
	return step.distance * math.clamp((elapsed - step.from) / (step.to - step.from), 0, 1)
end

return DuelMath
