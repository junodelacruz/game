--!strict
-- How the attacker gets into place before the blow, and how the clips make up the impact freeze. Pure, with tests.

local FinisherWalk = {}

-- The share, 0 to 1, of a movement over duration that is done at time: eased at both ends
function FinisherWalk.progress(time: number, duration: number): number
	local t = math.clamp(time / duration, 0, 1)
	return t * t * (3 - 2 * t)
end

-- How many times as fast a clip must play for over seconds to make up a freeze of held seconds
function FinisherWalk.catchUp(held: number, over: number): number
	return 1 + held / over
end

return FinisherWalk
