--!strict
-- Which sword animation plays, and how fast. Takes plain values, so it runs under Lune as well as Roblox.

local SwordAnimationLogic = {}

export type Track = "idle" | "run"

-- Humanoid states (Enum.HumanoidStateType names) in which a character is on the ground, standing or running
local GROUNDED: { [string]: boolean } = {
	Running = true, -- also the state of a character standing still
	RunningNoPhysics = true,
	Landed = true,
}

-- drawn is the character's drawn attribute, which is nil until it has a sword.
-- nil means neither plays, so Animate's animations show.
function SwordAnimationLogic.pick(
	drawn: unknown,
	state: string,
	speed: number,
	health: number,
	movingSpeed: number
): Track?
	if drawn ~= true or health <= 0 or not GROUNDED[state] then
		return nil
	end
	return if speed > movingSpeed then "run" else "idle"
end

-- Playback speed that keeps the feet on the ground, as Animate does for its run:
-- in proportion to the character's speed, and slower for longer legs (a higher HipHeight)
function SwordAnimationLogic.runRate(
	speed: number,
	hipHeight: number,
	referenceSpeed: number,
	referenceRate: number,
	referenceHipHeight: number
): number
	return speed / referenceSpeed * referenceRate / (hipHeight / referenceHipHeight)
end

return SwordAnimationLogic
