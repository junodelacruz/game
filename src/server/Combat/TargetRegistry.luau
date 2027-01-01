--!strict
-- The bookkeeping of DamageTargets: which target has which damage function. No Roblox calls.

local TargetRegistry = {}

-- What is special about a blow. charged, for a hit of a full charged slash, is its part of the whole, 0 to 1; heavy
-- stuns at once whatever the damage
export type Traits = { charged: number?, heavy: boolean? }
export type Damage<A> = (amount: number, attacker: A, traits: Traits?) -> ()
export type Registry<T, A> = { [T]: Damage<A> }

-- False if the target is already registered. The first owner keeps it, so two systems cannot share one by accident.
function TargetRegistry.add<T, A>(registry: Registry<T, A>, target: T, damage: Damage<A>): boolean
	if registry[target] then
		return false
	end
	registry[target] = damage
	return true
end

-- False if it was not registered
function TargetRegistry.remove<T, A>(registry: Registry<T, A>, target: T): boolean
	if not registry[target] then
		return false
	end
	registry[target] = nil
	return true
end

-- Does nothing to a target that is gone: one hit can remove another target of the same swing
function TargetRegistry.damage<T, A>(registry: Registry<T, A>, target: T, amount: number, attacker: A, traits: Traits?)
	local damage = registry[target]
	if damage then
		damage(amount, attacker, traits)
	end
end

return TargetRegistry
