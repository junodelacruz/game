--!strict
-- When a death clip is used and held. Pure, with tests.

local DeathRules = {}

-- Whether there is a clip to die with
function DeathRules.plays(clip: string): boolean
	return clip ~= ""
end

-- How long until a clip that has run for elapsed is to be frozen. A little before its end, because a clip that runs out
-- would stand the body up again.
function DeathRules.holdAfter(length: number, elapsed: number, fadeTime: number): number
	return math.max(0, length - elapsed - fadeTime)
end

-- The time from a death to the respawn: as set, unless the death takes longer
function DeathRules.respawnTime(set: number, length: number, linger: number): number
	return math.max(set, length + linger)
end

return DeathRules
