--!strict
-- A training dummy's health. Plain values only. A change makes a new state.

local DummyState = {}

export type Settings = { maxHealth: number, refillDelay: number, emptyRefillDelay: number }

export type State = {
	health: number,
	refillDelay: number?, -- seconds until full again; nil while full
}

function DummyState.new(settings: Settings): State
	return table.freeze({ health = settings.maxHealth })
end

-- An empty dummy takes nothing more, so hitting it does not put off its refill
function DummyState.damage(state: State, amount: number, settings: Settings): State
	if state.health <= 0 then
		return state
	end
	local health = math.max(0, state.health - amount)
	local delay = if health == 0 then settings.emptyRefillDelay else settings.refillDelay
	return table.freeze({ health = health, refillDelay = delay })
end

-- Called refillDelay seconds after damage made scheduled. A newer hit makes it do nothing.
function DummyState.refill(state: State, scheduled: State, settings: Settings): State
	if state ~= scheduled then
		return state
	end
	return DummyState.new(settings)
end

return DummyState
