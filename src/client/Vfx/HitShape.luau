--!strict
-- The shapes of a hit over time, and which swing it belongs to, as plain numbers. progress is 0 at the start of a
-- part's life and 1 at its end.

local HitShape = {}

export type Swing = { at: number, distance: number }
export type Arc = { at: number, span: number }

local TEAR_FROM = 0.4 -- the progress at which an arc starts to break in the middle

-- Fast at first, then slowing to a stop
function HitShape.easeOut(progress: number): number
	local left = 1 - math.clamp(progress, 0, 1)
	return 1 - left * left * left
end

-- The latest swing that could have made a hit seen now
function HitShape.findSwing(swings: { Swing }, now: number, maxDelay: number, maxReach: number): number?
	local best: number? = nil
	for index, swing in swings do
		if now - swing.at <= maxDelay and swing.distance <= maxReach then
			if not best or swing.at > swings[best].at then
				best = index
			end
		end
	end
	return best
end

-- Where a spike begins and ends, as shares of its length, and the share of its width. The far end is out within a
-- third of its life, then the near end follows it.
function HitShape.spike(progress: number): (number, number, number)
	local stop = HitShape.easeOut(progress * 3)
	local start = stop * math.clamp((progress - 0.2) / 0.8, 0, 1)
	return start, stop, 1 - math.clamp(progress, 0, 1)
end

-- The two angles of an arc of a ring: it turns, and shortens towards its middle
function HitShape.arc(arc: Arc, turn: number, progress: number): (number, number)
	local middle = arc.at + arc.span / 2 + turn * HitShape.easeOut(progress)
	local half = arc.span / 2 * (1 - 0.6 * progress * progress)
	return middle - half, middle + half
end

-- The share of an arc's width at a place along it, 0 to 1: pointed at the ends, and broken in the middle later on
function HitShape.arcWidth(along: number, progress: number): number
	if along <= 0 or along >= 1 or progress >= 1 then
		return 0
	end
	local width = math.sin(math.pi * along) ^ 0.7 * (1 - progress) ^ 0.7
	local tear = math.clamp((progress - TEAR_FROM) / 0.25, 0, 1)
	local fromMiddle = math.clamp(math.abs(along - 0.5) / 0.15, 0, 1)
	return width * (1 - tear * (1 - fromMiddle))
end

return HitShape
