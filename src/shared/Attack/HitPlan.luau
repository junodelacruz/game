--!strict
-- The arithmetic of an attack that hits more than once: the charged slash and the dash swing. Plain values only.

local HitPlan = {}

export type Hit = { damage: number }

function HitPlan.totalDamage(hits: { Hit }): number
	local total = 0
	for _, hit in hits do
		total += hit.damage
	end
	return total
end

-- The part of the whole attack that one hit is, 0 to 1
function HitPlan.share(hits: { Hit }, index: number): number
	return hits[index].damage / HitPlan.totalDamage(hits)
end

-- One hit's damage when the whole attack is worth total, as a charge let go early is
function HitPlan.damage(hits: { Hit }, index: number, total: number): number
	return total * hits[index].damage / HitPlan.totalDamage(hits)
end

-- Does a blow that got through stun at once? A full charge never does, whatever its damage. heavy marks a hit that
-- is one of several and stuns although it alone is under the threshold.
function HitPlan.stuns(amount: number, threshold: number, heavy: boolean?, charged: boolean): boolean
	return not charged and (heavy == true or amount >= threshold)
end

return HitPlan
