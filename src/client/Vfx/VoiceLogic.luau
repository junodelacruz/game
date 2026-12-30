--!strict
-- Which voice plays a sound next. A voice is one player of a sound; overlapping plays need several. Plain values only.

local VoiceLogic = {}

-- startedAt has the last start of each existing voice. Returns the first free voice, or one more than there are when
-- all are busy and max allows it, or the one that started longest ago.
function VoiceLogic.choose(startedAt: { number }, now: number, voiceTime: number, max: number): number
	local oldest = 1
	for index, at in startedAt do
		if now - at >= voiceTime then
			return index
		elseif at < startedAt[oldest] then
			oldest = index
		end
	end
	if #startedAt < max then
		return #startedAt + 1
	end
	return oldest
end

return VoiceLogic
