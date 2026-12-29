--!strict
-- Which sword animation plays, and how fast. Takes plain values, so it runs under Lune as well as Roblox.

local SwordAnimationLogic = {}

export type Track = "idle" | "run"
export type Swap = "draw" | "sheathe"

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

-- The clip to play when the drawn attribute goes from was to drawn, or nil for none. Whatever is playing stops.
-- nil for a new sword and for a dead character. playing is the clip still running, elapsed seconds into it.
function SwordAnimationLogic.transition(
	was: unknown,
	drawn: unknown,
	health: number,
	playing: Swap?,
	elapsed: number,
	playingSwapTime: number
): Swap?
	if type(was) ~= "boolean" or type(drawn) ~= "boolean" or was == drawn or health <= 0 then
		return nil
	end
	local wanted: Swap = if drawn then "draw" else "sheathe"
	-- Turned back before the sword changed place: the server moves nothing, so there is nothing to act out
	if playing and playing ~= wanted and elapsed < playingSwapTime then
		return nil
	end
	return wanted
end

-- Where to start a looping clip so it is at the same point of its cycle as another. nil until both have loaded.
function SwordAnimationLogic.matchedTime(fromTime: number, fromLength: number, toLength: number): number?
	if fromLength <= 0 or toLength <= 0 then
		return nil
	end
	return (fromTime / fromLength) % 1 * toLength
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
