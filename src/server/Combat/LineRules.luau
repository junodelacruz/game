--!strict
-- The rules of LineOfSight: which of the parts that rays hit block the line. No Roblox calls.

local LineRules = {}

export type Hit<T> = { part: T, transparency: number }
-- The first solid part on the line that is not in ignored. backward casts from the end to the start.
export type Cast<T> = (backward: boolean, ignored: { T }) -> Hit<T>?
export type Config = { invisibleFrom: number, maxInvisibleParts: number }

-- Casts both ways, because a ray does not report a part it starts inside
function LineRules.isClear<T>(cast: Cast<T>, config: Config): boolean
	local ignored: { T } = {}
	for _, backward in { false, true } do
		local hit = cast(backward, ignored)
		while hit do
			if hit.transparency < config.invisibleFrom or #ignored >= config.maxInvisibleParts then
				return false
			end
			table.insert(ignored, hit.part)
			hit = cast(backward, ignored)
		end
	end
	return true
end

return LineRules
