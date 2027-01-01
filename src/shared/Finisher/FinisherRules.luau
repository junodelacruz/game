--!strict
-- When an enemy may be finished and from where. Pure: used by the server to decide and by the client for its cue.

local FinisherRules = {}

export type Target = {
	mode: string,
	health: number,
	maxHealth: number,
	finishing: boolean?, -- one is under way
}

export type Rules = { lowHealthShare: number }

-- Until when it may be finished: math.huge, because nothing says when low health ends. Nil if it may not.
function FinisherRules.openUntil(target: Target, rules: Rules): number?
	if target.mode == "defeated" or target.mode == "return" or target.finishing or target.health <= 0 then
		return nil
	end
	if target.health <= target.maxHealth * rules.lowHealthShare then
		return math.huge
	end
	return nil
end

-- Whether the defeated body stays, lying where its clip left it, instead of falling apart: only after a finisher, and
-- only with a clip that lays it down (the placeholder leaves it standing)
function FinisherRules.staysDown(wasFinished: boolean?, clip: string): boolean
	return wasFinished == true and clip ~= ""
end

-- Whether a target dx, dy, dz away is near enough
function FinisherRules.inReach(dx: number, dy: number, dz: number, range: number, maxHeight: number): boolean
	return math.abs(dy) <= maxHeight and dx * dx + dz * dz <= range * range
end

return FinisherRules
