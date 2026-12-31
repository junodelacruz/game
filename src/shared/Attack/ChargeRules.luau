--!strict
-- The charged slash: when a held swing becomes a charge and what the charge is worth. Plain values only. The client
-- uses shouldCharge, the server the rest.

local ChargeRules = {}

export type Settings = {
	holdTime: number,
	fullTime: number,
	damage: number, -- of a full charge
}

-- Is the button still down from the press that started the swing? down alone is not enough: while clicking fast the
-- button is often down, but from a later click. Presses are counted from the first.
function ChargeRules.stillHeld(down: boolean, presses: number, swingPress: number): boolean
	return down and presses == swingPress
end

-- holding is whether the button has stayed down since the swing started. A swing at or past its hit is too late.
function ChargeRules.shouldCharge(holding: boolean, elapsed: number, holdTime: number, hitTime: number): boolean
	return holding and elapsed >= holdTime and elapsed < hitTime
end

-- held is the time since the press, as the server saw it. early is how much sooner than holdTime a request may
-- arrive, because of the network.
function ChargeRules.longEnough(held: number, holdTime: number, early: number): boolean
	return held >= holdTime - early
end

-- All or nothing: a full charge does its damage, anything less only what the attack does without charging. A full
-- charge counts a little early too, so that letting go as it is reached is not short by the network's jitter.
function ChargeRules.damage(held: number, settings: Settings, early: number, normal: number): number
	return if held >= settings.fullTime - early then settings.damage else normal
end

return ChargeRules
