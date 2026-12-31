--!strict
-- How fast an enemy's clips play. Plain numbers only.

local ClipSpeed = {}

export type RunReference = { referenceSpeed: number, referenceRate: number, referenceHipHeight: number }

-- For the attack clip until it hits, so that it hits when the wind-up ends. After that it plays at 1.
function ClipSpeed.windUp(clipHitTime: number, windUp: number): number
	return clipHitTime / windUp
end

-- For the run, so that the feet do not slide: faster for a faster enemy, slower for longer legs (as players' runs do)
function ClipSpeed.run(speed: number, hipHeight: number, reference: RunReference): number
	return speed / reference.referenceSpeed * reference.referenceRate * reference.referenceHipHeight / hipHeight
end

return ClipSpeed
