--!strict
-- When a running foot lands, from its height alone. Plain values only.

local StepLogic = {}

export type Settings = { lift: number, land: number, minSpeed: number }

-- lifted says whether the foot has been up since it last landed. Returns the new value, and whether it lands now.
-- Two heights, not one, so that a planted foot that shakes a little does not land again. A foot that comes down while
-- the character is too slow counts as landed, without dust.
function StepLogic.update(lifted: boolean, height: number, speed: number, settings: Settings): (boolean, boolean)
	if height >= settings.lift then
		return true, false
	elseif lifted and height <= settings.land then
		return false, speed >= settings.minSpeed
	end
	return lifted, false
end

return StepLogic
