--!strict
-- The timing of a swing whose clip does not play at normal speed until it hits, as enemies' do. Plain numbers only.

local SwingTiming = {}

-- How fast the clip plays until the hit. The server sets it (ClipSpeed.windUp), but a track's Speed does not replicate,
-- so clients work it out from the same values.
function SwingTiming.speedToHit(clipHitTime: number, windUp: number): number
	return clipHitTime / windUp
end

-- Turns the seconds since a marker into seconds of the clip. The hit is toHit after the marker, in the clip's own
-- time; until then the clip plays at speed, and after it at 1.
function SwingTiming.clipTime(sinceMarker: number, toHit: number, speed: number): number
	return math.min(sinceMarker * speed, toHit) + math.max(sinceMarker - toHit / speed, 0)
end

return SwingTiming
