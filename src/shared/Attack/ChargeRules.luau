--!strict
-- The charged slash: when a held swing becomes a charge and what the charge is worth. Plain values only. The client
-- uses shouldCharge, the server the rest.

local ChargeRules = {}

export type Settings = {
	holdTime: number,
	fullTime: number,
	minDamage: number,
	maxDamage: number,
}

-- holding is whether the button has stayed down since the swing started. A swing at or past its hit is too late.
function ChargeRules.shouldCharge(holding: boolean, elapsed: number, holdTime: number, hitTime: number): boolean
	return holding and elapsed >= holdTime and elapsed < hitTime
end

-- held is the time since the press, as the server saw it. early is how much sooner than holdTime a request may
-- arrive, because of the network.
function ChargeRules.longEnough(held: number, holdTime: number, early: number): boolean
	return held >= holdTime - early
end

-- More the longer it was held, from minDamage at holdTime to maxDamage at fullTime. A full charge counts a little
-- early too, so that letting go as it is reached is not short by the network's jitter.
function ChargeRules.damage(held: number, settings: Settings, early: number): number
	local from = settings.holdTime
	local full = settings.fullTime - early
	local share = math.clamp((held - from) / (full - from), 0, 1)
	return math.floor(settings.minDamage + (settings.maxDamage - settings.minDamage) * share + 0.5)
end

return ChargeRules
