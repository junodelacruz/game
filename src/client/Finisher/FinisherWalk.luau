--!strict
-- How the attacker walks in before the blow: eased from the start to the stabbing spot. Pure, with tests.

local AttackLogic = require("../Attack/AttackLogic")

local FinisherWalk = {}

export type Settings = { distance: number, time: number, settle: number }

-- How much of a walk of this length is still ahead at a time
function FinisherWalk.remaining(time: number, distance: number, settings: Settings): number
	local keys = { { time = 0, distance = 0 }, { time = settings.time, distance = distance } }
	return distance - AttackLogic.stepDistance(keys, time)
end

-- The share, 0 to 1, of the way from where the attacker was onto the walk's line
function FinisherWalk.settled(time: number, settings: Settings): number
	local t = math.clamp(time / settings.settle, 0, 1)
	return t * t * (3 - 2 * t)
end

return FinisherWalk
