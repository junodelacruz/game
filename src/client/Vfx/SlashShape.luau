--!strict
-- The shape of a slash over time, as plain numbers. A ribbon is one strip of it: a row of nodes, each with a place
-- along the sweep (0 to 1), a distance in from the outer edge, and a width. SlashView places them in the world.

local SlashShape = {}

export type Timing = { reveal: number, hold: number, fade: number }

export type Tear = { joint: number, at: number }

export type Ribbon = {
	from: number, -- the lane it fills, as shares of the slash's width
	to: number,
	start: number?, -- the part of the sweep it covers
	stop: number?,
	trail: number?, -- its greatest length behind the leading end
	hold: number?, -- instead of timing.hold
	fadeScale: number, -- times timing.fade
	tears: { Tear }?,
}

export type Node = { u: number, offset: number, width: number }

local THINNED = 0.6 -- the share of its width a ribbon has lost at the end of the fade
local TEAR_TIME = 0.3 -- the share of the fade a tear takes to open

-- The share of the full width along the sweep: a long point where the swing began, a blunter one where it ends
function SlashShape.profile(u: number, peak: number): number
	if u <= 0 or u >= 1 then
		return 0
	elseif u < peak then
		return math.sin(math.pi / 2 * u / peak) ^ 1.4
	end
	return math.sin(math.pi / 2 * (1 - u) / (1 - peak)) ^ 0.8
end

function SlashShape.life(ribbon: Ribbon, timing: Timing): number
	return timing.reveal + (ribbon.hold or timing.hold) + timing.fade * ribbon.fadeScale
end

function SlashShape.longestLife(ribbons: { Ribbon }, timing: Timing): number
	local longest = 0
	for _, ribbon in ribbons do
		longest = math.max(longest, SlashShape.life(ribbon, timing))
	end
	return longest
end

-- How far the fade has come, 0 to 1
function SlashShape.fadeProgress(ribbon: Ribbon, timing: Timing, time: number): number
	local fade = timing.fade * ribbon.fadeScale
	return math.clamp((time - SlashShape.life(ribbon, timing) + fade) / fade, 0, 1)
end

-- The part of the sweep that shows: the leading end runs ahead, and in the fade the other end catches up
function SlashShape.window(ribbon: Ribbon, timing: Timing, time: number): (number, number)
	local remaining = 1 - math.clamp(time / timing.reveal, 0, 1)
	local head = 1 - remaining * remaining
	local tail = SlashShape.fadeProgress(ribbon, timing, time) ^ 1.5
	if ribbon.trail then
		tail = math.max(tail, head - ribbon.trail)
	end
	local start, stop = ribbon.start or 0, ribbon.stop or 1
	head = math.clamp(head, start, stop)
	return math.min(math.clamp(tail, start, stop), head), head
end

-- The ribbon at a time, or nil while there is nothing to see. pieces + 1 nodes, the first and last with no width, so
-- both ends are always pointed.
function SlashShape.nodes(
	ribbon: Ribbon,
	timing: Timing,
	time: number,
	width: number, -- of the whole slash at its widest
	peak: number,
	pieces: number
): { Node }?
	local tail, head = SlashShape.window(ribbon, timing, time)
	if head - tail < 0.01 then
		return nil
	end
	local faded = SlashShape.fadeProgress(ribbon, timing, time)
	local nodes: { Node } = table.create(pieces + 1)
	for index = 0, pieces do
		local u = tail + (head - tail) * index / pieces
		local across = width * SlashShape.profile(u, peak)
		local share = if index == 0 or index == pieces then 0 else 1 - THINNED * faded
		for _, tear in ribbon.tears or {} do
			if tear.joint == index then
				share *= 1 - math.clamp((faded - tear.at) / TEAR_TIME, 0, 1)
			end
		end
		nodes[index + 1] = {
			u = u,
			offset = across * (ribbon.from + ribbon.to) / 2,
			width = across * (ribbon.to - ribbon.from) * share,
		}
	end
	return nodes
end

-- The width share of a scratch at a place along it, wearing away from its start like the slash
function SlashShape.scratchWidth(along: number, faded: number): number
	if along <= 0 or along >= 1 then
		return 0
	end
	return math.sin(math.pi * along) * math.clamp((along - faded) * 4 + 1 - faded, 0, 1)
end

-- The longest unbroken run of places close enough to the ground: first and last index, or nil if under two
function SlashShape.contactRun(heights: { number | false }, reach: number): (number?, number?)
	local first: number?, last: number? = nil, nil
	local from: number? = nil
	for index = 1, #heights + 1 do
		local height = heights[index]
		if height and math.abs(height) <= reach then
			from = from or index
		else
			if from and index - 1 > from and (not first or not last or index - 1 - from > last - first) then
				first, last = from, index - 1
			end
			from = nil
		end
	end
	return first, last
end

return SlashShape
