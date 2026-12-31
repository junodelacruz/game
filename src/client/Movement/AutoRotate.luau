--!strict
-- The one place that turns a humanoid's AutoRotate off. Several things want it off at once (the combat facing, a
-- conversation), so each holds it under its own name, and what it was comes back when the last one lets go. Were each
-- to save and restore it alone, one could save the other's "off" and leave the character stuck facing one way.
-- A humanoid is anything with AutoRotate here, so tests can pass a table.

local AutoRotate = {}

export type Turnable = { AutoRotate: boolean }
type Entry = { original: boolean, reasons: { [string]: true } }

local held: { [any]: Entry } = setmetatable({}, { __mode = "k" }) :: any

function AutoRotate.hold(humanoid: Turnable, reason: string)
	local entry = held[humanoid]
	if not entry then
		entry = { original = humanoid.AutoRotate, reasons = {} }
		held[humanoid] = entry
	end
	entry.reasons[reason] = true
	humanoid.AutoRotate = false
end

-- Does nothing if that reason does not hold it
function AutoRotate.release(humanoid: Turnable, reason: string)
	local entry = held[humanoid]
	if not entry or not entry.reasons[reason] then
		return
	end
	entry.reasons[reason] = nil
	if next(entry.reasons) == nil then
		held[humanoid] = nil
		humanoid.AutoRotate = entry.original
	end
end

return AutoRotate
