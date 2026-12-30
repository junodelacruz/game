--!strict
-- Lines and broken rings in white with a wider black copy behind, shared by the hit and the glint. HitShape has the
-- shapes over time.

local BeamStrip = require(script.Parent.BeamStrip)
local HitShape = require(script.Parent.HitShape)

local Strokes = {}

type Strip = BeamStrip.Strip

-- A white strip and the wider black one behind it
export type Pair = { white: Strip, dark: Strip? }

export type Ring = { settings: any, arcs: { Pair }, darkScale: number }

function Strokes.newPair(anchor: Part, settings: any, pieces: number, segments: number, faceCamera: boolean?): Pair
	return {
		white = BeamStrip.new(anchor, settings.look, pieces, segments, faceCamera),
		dark = if settings.dark then BeamStrip.new(anchor, settings.dark, pieces, segments, faceCamera) else nil,
	}
end

function Strokes.newRing(anchor: Part, settings: any, looks: any, pieces: number): Ring
	local arcs = {}
	for index in settings.arcs do
		arcs[index] = Strokes.newPair(anchor, looks, pieces, 4)
	end
	return { settings = settings, arcs = arcs, darkScale = looks.darkScale or 1 }
end

function Strokes.hidePair(pair: Pair)
	BeamStrip.hide(pair.white)
	if pair.dark then
		BeamStrip.hide(pair.dark)
	end
end

function Strokes.drawPair(pair: Pair, widths: { number }, darkScale: number)
	BeamStrip.draw(pair.white, widths)
	if pair.dark then
		local wider = table.create(#widths)
		for index, width in widths do
			wider[index] = width * darkScale
		end
		BeamStrip.draw(pair.dark, wider)
	end
end

function Strokes.place(pair: Pair, index: number, point: CFrame)
	pair.white.points[index].CFrame = point
	if pair.dark then
		pair.dark.points[index].CFrame = point
	end
end

-- A straight point in the anchor's plane, widest at middle
function Strokes.drawLine(pair: Pair, angle: number, from: number, to: number, width: number, darkScale: number)
	local along = Vector3.new(math.cos(angle), math.sin(angle), 0)
	local across = Vector3.new(-along.Y, along.X, 0)
	for index = 1, 3 do
		local distance = from + (to - from) * (index - 1) / 2
		Strokes.place(pair, index, CFrame.fromMatrix(along * distance, along, across))
	end
	Strokes.drawPair(pair, { 0, width, 0 }, darkScale)
end

function Strokes.drawRing(ring: Ring, time: number, scale: number)
	local settings = ring.settings
	local progress = time / settings.life
	local spread = HitShape.easeOut(progress)
	local radius = (settings.radius.from + (settings.radius.to - settings.radius.from) * spread) * scale
	for index, pair in ring.arcs do
		if progress >= 1 then
			Strokes.hidePair(pair)
			continue
		end
		local from, to = HitShape.arc(settings.arcs[index], settings.turn, progress)
		local pieces = #pair.white.beams
		local widths = table.create(pieces + 1)
		for step = 0, pieces do
			local along = step / pieces
			local angle = math.rad(from + (to - from) * along)
			local outward = Vector3.new(math.cos(angle), math.sin(angle), 0)
			local tangent = Vector3.new(-outward.Y, outward.X, 0)
			Strokes.place(pair, step + 1, CFrame.fromMatrix(outward * radius, tangent, outward))
			widths[step + 1] = settings.width * scale * HitShape.arcWidth(along, progress)
		end
		Strokes.drawPair(pair, widths, ring.darkScale)
	end
end

return Strokes
