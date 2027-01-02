--!strict
-- How fast an enemy's clips play. Plain numbers only.

local ClipSpeed = {}

export type RunReference = { referenceSpeed: number, referenceRate: number, referenceHipHeight: number }

-- For the attack clip, this long into a swing. It rises into the raised pose, strikeTime short of the clip's hit,
-- holds it for hold, and then strikes at normal speed, so every swing hits the same time after it starts to move.
function ClipSpeed.swing(elapsed: number, windUp: number, hold: number, strikeTime: number, clipHitTime: number): number
	if elapsed < windUp - strikeTime then
		return (clipHitTime - strikeTime) / (windUp - strikeTime)
	elseif elapsed < windUp + hold - strikeTime then
		return 0
	end
	return 1
end

-- Where in the attack clip that swing is, this long into it: what the speeds above add up to. A client that hears of
-- a swing late starts there, so the blade still arrives on time.
function ClipSpeed.position(
	elapsed: number,
	windUp: number,
	hold: number,
	strikeTime: number,
	clipHitTime: number
): number
	local rise, raised = windUp - strikeTime, clipHitTime - strikeTime
	if elapsed < rise then
		return math.max(0, elapsed) * raised / rise
	end
	return raised + math.max(0, elapsed - rise - hold)
end

-- Whether the legs of an attack show, instead of its run or idle: not while it still runs at its target, and always from
-- the start of the lunge, which the attack's own step carries
function ClipSpeed.legsShow(untilHit: number, lungeTime: number, speed: number, legsSpeed: number): boolean
	return untilHit <= lungeTime or speed <= legsSpeed
end

-- For the run, so that the feet do not slide: faster for a faster enemy, slower for longer legs (as players' runs do)
function ClipSpeed.run(speed: number, hipHeight: number, reference: RunReference): number
	return speed / reference.referenceSpeed * reference.referenceRate * reference.referenceHipHeight / hipHeight
end

return ClipSpeed
