--!strict
-- When the sword idle plays. Takes plain values, so it runs under Lune as well as Roblox.

local SwordIdleLogic = {}

-- Humanoid states (Enum.HumanoidStateType names) in which a character can be standing
local STANDING: { [string]: boolean } = {
	Running = true, -- also the state of a character standing still
	RunningNoPhysics = true,
	Landed = true,
}

-- drawn is the character's drawn attribute, which is nil until it has a sword
function SwordIdleLogic.shouldPlay(
	drawn: unknown,
	state: string,
	speed: number,
	health: number,
	movingSpeed: number
): boolean
	return drawn == true and health > 0 and STANDING[state] == true and speed <= movingSpeed
end

return SwordIdleLogic
