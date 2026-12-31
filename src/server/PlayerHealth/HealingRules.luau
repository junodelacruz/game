--!strict
-- The rules for player healing. Plain values only, so they can be tested without Roblox.

local HealingRules = {}

-- Roblox puts a Script with this name in every character, which heals even in combat
function HealingRules.isDefaultHealScript(name: string, className: string): boolean
	return name == "Health" and className == "Script"
end

-- Health after `elapsed` seconds. perSecond is a share of max health. The dead, and players in combat, do not heal.
function HealingRules.heal(
	health: number,
	maxHealth: number,
	inCombat: boolean,
	elapsed: number,
	perSecond: number
): number
	if inCombat or health <= 0 or health >= maxHealth then
		return health
	end
	return math.min(maxHealth, health + maxHealth * perSecond * elapsed)
end

return HealingRules
