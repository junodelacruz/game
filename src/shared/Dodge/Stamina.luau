--!strict
-- The stamina that rolls spend. Plain values only, with the time passed in, used by both sides: the server decides and
-- the client keeps its own copy, so a press answers at once. A state is never edited.

local Stamina = {}

export type Rules = {
	max: number,
	cost: number, -- of one roll
	regen: number, -- per second
	delay: number, -- from the last roll until it fills again
}
-- value is what was left at spentAt. nil is a full bar that nothing was spent from.
export type State = { value: number, spentAt: number }

function Stamina.value(state: State?, now: number, rules: Rules): number
	if not state then
		return rules.max
	end
	local filling = math.max(0, now - state.spentAt - rules.delay)
	return math.min(rules.max, state.value + filling * rules.regen)
end

-- early is how much sooner than the client the server may see a roll; see Config/Dodge cooldownSlack
function Stamina.canSpend(state: State?, now: number, rules: Rules, early: number): boolean
	return Stamina.value(state, now + early, rules) >= rules.cost - 1e-9
end

function Stamina.spend(state: State?, now: number, rules: Rules): State
	return table.freeze({ value = math.max(0, Stamina.value(state, now, rules) - rules.cost), spentAt = now })
end

return Stamina
