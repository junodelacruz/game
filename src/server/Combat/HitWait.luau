--!strict
-- Hits that have landed but are not judged yet, because the dodge that answers one may still be on its way. Plain
-- values only. Whoever takes a due hit checks the dodge at its `at`, the moment the blade arrived.

local HitWait = {}

export type Hit = { at: number }

-- Splits into the hits to judge now and the ones still waiting, both in their old order
function HitWait.split<T>(pending: { T & Hit }, now: number, wait: number): ({ T & Hit }, { T & Hit })
	local due: { T & Hit }, waiting: { T & Hit } = {}, {}
	for _, hit in pending do
		table.insert(if now >= hit.at + wait then due else waiting, hit)
	end
	return due, waiting
end

return HitWait
