--!strict
-- Hits that have landed but are not judged yet, because the dodge that answers one may still be on its way. Plain
-- values only. Whoever takes a due hit checks the dodge at its `at`, the moment the blade arrived.

local HitWait = {}

export type Hit = { at: number, wait: number }

-- How long to hold a hit on a player with this ping: the time their press may still be on its way, and margin for
-- jitter and frames, never more than cap. So damage shows with the blade on a good connection.
function HitWait.forPing(ping: number, margin: number, cap: number): number
	-- NaN is the only number that is not equal to itself
	if ping ~= ping then
		return cap
	end
	return math.clamp(ping + margin, 0, cap)
end

-- Splits into the hits to judge now and the ones still waiting, both in their old order
function HitWait.split<T>(pending: { T & Hit }, now: number): ({ T & Hit }, { T & Hit })
	local due: { T & Hit }, waiting: { T & Hit } = {}, {}
	for _, hit in pending do
		table.insert(if now >= hit.at + hit.wait then due else waiting, hit)
	end
	return due, waiting
end

return HitWait
