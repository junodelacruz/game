--!strict
-- When each tone of the impact frames shows. Pure, with tests.

local ImpactShape = {}

export type Frame = { tone: string, time: number }
export type Settings = { frames: { Frame }, fade: number }

-- The tone at elapsed seconds after the blow and how strongly it shows, 1 to 0. Nil once they are over.
function ImpactShape.at(elapsed: number, settings: Settings): (string?, number)
	if elapsed < 0 then
		return nil, 0
	end
	local passed = 0
	local last: string? = nil
	for _, frame in settings.frames do
		passed += frame.time
		last = frame.tone
		if elapsed < passed then
			return frame.tone, 1
		end
	end
	local faded = (elapsed - passed) / settings.fade
	if faded >= 1 then
		return nil, 0
	end
	return last, (1 - faded) ^ 2
end

-- How long the held frames last, without the fade
function ImpactShape.holdTime(settings: Settings): number
	local total = 0
	for _, frame in settings.frames do
		total += frame.time
	end
	return total
end

return ImpactShape
