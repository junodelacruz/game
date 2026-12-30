--!strict
-- A strip is a row of Beams that share their ends, for a shape whose width changes along it. Its points lie with X
-- along the strip and Y across it.

local BeamStrip = {}

export type Look = {
	color: Color3,
	transparency: number,
	glow: number, -- LightEmission
	brightness: number?,
	zOffset: number,
}

export type Strip = { points: { Attachment }, beams: { Beam } }

-- An invisible part to hold an effect's attachments and beams
function BeamStrip.newAnchor(name: string): Part
	local anchor = Instance.new("Part")
	anchor.Name = name
	anchor.Size = Vector3.one
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	return anchor
end

function BeamStrip.new(anchor: Part, look: Look, pieces: number, segments: number, faceCamera: boolean?): Strip
	local points: { Attachment }, beams: { Beam } = {}, {}
	for index = 1, pieces + 1 do
		local point = Instance.new("Attachment")
		point.Parent = anchor
		points[index] = point
		if index > 1 then
			local beam = Instance.new("Beam")
			beam.FaceCamera = faceCamera == true
			beam.Segments = segments
			beam.Color = ColorSequence.new(look.color)
			beam.Transparency = NumberSequence.new(look.transparency)
			beam.LightEmission = look.glow
			beam.LightInfluence = 0
			beam.Brightness = look.brightness or 1
			beam.ZOffset = look.zOffset
			beam.Attachment0 = points[index - 1]
			beam.Attachment1 = point
			beam.Enabled = false
			beam.Parent = anchor
			beams[index - 1] = beam
		end
	end
	return { points = points, beams = beams }
end

function BeamStrip.hide(strip: Strip)
	for _, beam in strip.beams do
		beam.Enabled = false
	end
end

-- Sets the width at each point, and curves the beams between them. Place the points first.
function BeamStrip.draw(strip: Strip, widths: { number })
	for index, beam in strip.beams do
		local w0, w1 = widths[index], widths[index + 1]
		local visible = w0 > 0.005 or w1 > 0.005
		beam.Enabled = visible
		if visible then
			-- A third of the distance makes the curve follow a circle closely for angles this small
			local handle = (strip.points[index + 1].Position - strip.points[index].Position).Magnitude / 3
			beam.CurveSize0, beam.CurveSize1 = handle, handle
			beam.Width0, beam.Width1 = w0, w1
		end
	end
end

return BeamStrip
