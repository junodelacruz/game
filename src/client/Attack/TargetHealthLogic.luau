--!strict
-- What a target's health attributes mean for the health bar and the hit effects. No Roblox calls.
-- Attributes can hold anything, or nothing yet, so the values are checked here.

local TargetHealthLogic = {}

-- How much health was lost. 0 when it stayed the same or was refilled.
function TargetHealthLogic.damage(before: unknown, now: unknown): number
	if type(before) ~= "number" or type(now) ~= "number" then
		return 0
	end
	return math.max(before - now, 0)
end

-- How full the bar is, 0 to 1
function TargetHealthLogic.fill(health: unknown, max: unknown): number
	if type(health) ~= "number" or type(max) ~= "number" or max <= 0 then
		return 0
	end
	return health / max
end

return TargetHealthLogic
