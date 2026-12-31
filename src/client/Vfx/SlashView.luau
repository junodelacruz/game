--!strict
-- Draws slashes: each ribbon of SlashShape is a row of Beams, plus slivers, a scratch on the ground and a light.
-- Built in code and reused, so a swing creates nothing once the first few have been shown.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.AttackVfx).slash
local BeamStrip = require(script.Parent.BeamStrip)
local EffectLoop = require(script.Parent.EffectLoop)
local SlashShape = require(script.Parent.SlashShape)
local SwingTiming = require(script.Parent.SwingTiming)

local SlashView = {}

type Shape = {
	kind: string,
	width: number,
	peak: number,
	-- arc
	center: Vector3?,
	radius: number?,
	from: number?,
	to: number?,
	pitch: number?,
	roll: number?,
	bank: number?,
	-- thrust
	start: Vector3?,
	stop: Vector3?,
}

type Strip = BeamStrip.Strip
type Sliver = { strip: Strip, origin: Vector3, velocity: Vector3 }

type Slash = {
	anchor: Part,
	strips: { Strip },
	scratch: Strip,
	scratchPoints: { CFrame }?,
	slivers: { Sliver },
	light: PointLight,
	shape: Shape,
	ribbons: { any },
	root: BasePart,
	frame: CFrame, -- the shape's own axes, relative to the anchor
	settled: boolean, -- the reveal is over and it no longer follows the character
	life: number,
}

local free: { [string]: { Slash } } = {} -- by kind
local random = Random.new()

local function build(kind: string): Slash
	local anchor = BeamStrip.newAnchor("Slash")
	local ribbons = (Config.ribbons :: any)[kind]
	local strips = {}
	for index, ribbon in ribbons do
		strips[index] = BeamStrip.new(anchor, ribbon, Config.pieces, Config.segments, ribbon.cone ~= nil)
	end

	local white = { color = Config.light.color, transparency = 0, glow = 0.4, zOffset = 0.1 }
	local slivers = {}
	for index = 1, Config.slivers.count do
		slivers[index] = {
			strip = BeamStrip.new(anchor, white, 1, 1, true),
			origin = Vector3.zero,
			velocity = Vector3.zero,
		}
	end

	local lamp = Instance.new("Attachment")
	lamp.Position = Vector3.new(0, 0, -Config.light.forward)
	lamp.Parent = anchor
	local light = Instance.new("PointLight")
	light.Color = Config.light.color
	light.Range = Config.light.range
	light.Shadows = false
	light.Parent = lamp

	return {
		anchor = anchor,
		strips = strips,
		scratch = BeamStrip.new(anchor, white, Config.pieces, Config.segments),
		slivers = slivers,
		light = light,
		ribbons = ribbons,
	} :: any
end

-- Where a place along the sweep is, in the anchor's space: X along the sweep, Y across it, away from the middle
local function pointAt(slash: Slash, u: number, offset: number, drift: number, ribbon: any?): CFrame
	local shape = slash.shape
	if shape.kind == "thrust" then
		local start, stop = shape.start :: Vector3, shape.stop :: Vector3
		if ribbon and ribbon.cone then
			local turn = math.rad(ribbon.spin)
			local out = Vector3.new(math.cos(turn), math.sin(turn), 0) * ribbon.cone
			local first = Vector3.new(stop.X, stop.Y, start.Z) + out
			local forward = (stop - first).Unit
			local across = Vector3.xAxis - forward * forward.X -- at a right angle to it
			return CFrame.fromMatrix(first:Lerp(stop, u) + forward * drift, forward, across.Unit)
		end
		local position = Vector3.new(offset, 0, -(u * (stop - start).Magnitude + drift))
		return slash.frame * CFrame.fromMatrix(position, -Vector3.zAxis, Vector3.xAxis)
	end
	local from, to = shape.from :: number, shape.to :: number
	local angle = math.rad(from + (to - from) * u)
	local bank = math.rad(shape.bank :: number)
	local outward = Vector3.new(math.sin(angle), 0, -math.cos(angle))
	local along = Vector3.new(math.cos(angle), 0, math.sin(angle)) * math.sign(to - from)
	local across = outward * math.cos(bank) + Vector3.yAxis * math.sin(bank)
	local position = outward * ((shape.radius :: number) + drift) - across * offset
	return slash.frame * CFrame.fromMatrix(position, along, across)
end

-- Finds the ground under an arc, once it has stopped moving with the character
local function placeScratch(slash: Slash)
	if slash.shape.kind ~= "arc" then
		return
	end
	local settings = Config.scratch
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { slash.root.Parent :: Instance }
	params.RespectCanCollide = true

	local SAMPLES = 24
	local above = 4
	local heights: { number | false } = {}
	local ground: { RaycastResult } = {}
	for index = 1, SAMPLES do
		local point = (slash.anchor.CFrame * pointAt(slash, index / (SAMPLES + 1), 0, 0)).Position
		local origin = point + Vector3.yAxis * above
		local hit = Workspace:Raycast(origin, -Vector3.yAxis * (above + settings.reach), params)
		heights[index] = if hit then hit.Distance - above else false
		if hit then
			ground[index] = hit
		end
	end
	local first, last = SlashShape.contactRun(heights, settings.reach)
	if not first or not last then
		return
	end

	local points = {}
	for index = 0, Config.pieces do
		local place = first + (last - first) * index / Config.pieces
		local low = math.min(math.floor(place), last - 1)
		local a, b = ground[low], ground[low + 1]
		local normal = a.Normal
		local position = a.Position:Lerp(b.Position, place - low) + normal * settings.lift
		local along = b.Position - a.Position
		if along.Magnitude < 1e-3 then
			return
		end
		points[index + 1] = CFrame.fromMatrix(position, along.Unit, normal:Cross(along).Unit)
	end
	slash.scratchPoints = points
	slash.life = math.max(slash.life, Config.timing.reveal + settings.fade)
	for index, point in points do
		slash.scratch.points[index].WorldCFrame = point
	end
end

local function throwSlivers(slash: Slash)
	local settings = Config.slivers
	local spread = math.rad(settings.spread)
	for _, sliver in slash.slivers do
		local u = random:NextNumber(settings.from, 1)
		local start = pointAt(slash, u, random:NextNumber(0, 0.6) * slash.shape.width * 0.5, 0)
		local turn = CFrame.Angles(0, random:NextNumber(-spread, spread), random:NextNumber(-spread, spread))
		sliver.origin = start.Position
		sliver.velocity = (start * turn).RightVector * random:NextNumber(settings.speed.min, settings.speed.max)
	end
end

local function drawSlivers(slash: Slash, time: number)
	local settings = Config.slivers
	local t = time / settings.life
	for _, sliver in slash.slivers do
		if t < 1 then
			local gone = settings.life * (t - t * t / 2) -- slows to a stop
			local back, front = sliver.strip.points[1], sliver.strip.points[2]
			front.Position = sliver.origin + sliver.velocity * gone
			back.Position = front.Position - sliver.velocity.Unit * settings.length * (1 - t)
			BeamStrip.draw(sliver.strip, { 0, settings.width * (1 - t) })
		else
			BeamStrip.hide(sliver.strip)
		end
	end
end

local function update(slash: Slash, time: number)
	local timing = Config.timing
	if not slash.settled then
		if slash.root:IsDescendantOf(Workspace) then
			slash.anchor.CFrame = slash.root.CFrame
		end
		if time >= timing.reveal then
			slash.settled = true
			placeScratch(slash)
			throwSlivers(slash)
		end
	end

	local drift = Config.drift * math.clamp(time / slash.life, 0, 1)
	for index, ribbon in slash.ribbons do
		local strip = slash.strips[index]
		local nodes = SlashShape.nodes(ribbon, timing, time, slash.shape.width, slash.shape.peak, Config.pieces)
		if nodes then
			local widths = {}
			for place, node in nodes do
				strip.points[place].CFrame = pointAt(slash, node.u, node.offset, drift, ribbon)
				widths[place] = node.width
			end
			BeamStrip.draw(strip, widths)
		else
			BeamStrip.hide(strip)
		end
	end

	if slash.settled then
		local since = time - timing.reveal
		drawSlivers(slash, since)
		if slash.scratchPoints then
			local widths = {}
			for index = 0, Config.pieces do
				local share = SlashShape.scratchWidth(index / Config.pieces, math.min(since / Config.scratch.fade, 1))
				widths[index + 1] = Config.scratch.width * share
			end
			BeamStrip.draw(slash.scratch, widths)
		end
	end

	local dim = math.clamp((time - timing.reveal) / Config.light.fade, 0, 1)
	slash.light.Brightness = Config.light.brightness * (1 - dim)
	slash.light.Enabled = dim < 1
end

local function release(slash: Slash)
	for _, strip in slash.strips do
		BeamStrip.hide(strip)
	end
	BeamStrip.hide(slash.scratch)
	for _, sliver in slash.slivers do
		BeamStrip.hide(sliver.strip)
	end
	slash.light.Enabled = false
	slash.anchor.Parent = nil
	local pool = free[slash.shape.kind] or {}
	free[slash.shape.kind] = pool
	table.insert(pool, slash)
end

-- A thrust is flat, so it is turned to face this player's camera. An arc lies in the plane of its swing.
local function frameOf(shape: Shape, root: BasePart): CFrame
	if shape.kind ~= "thrust" then
		return CFrame.new(shape.center :: Vector3)
			* CFrame.Angles(math.rad(shape.pitch :: number), 0, math.rad(shape.roll :: number))
	end
	local start, stop = shape.start :: Vector3, shape.stop :: Vector3
	local camera = (Workspace.CurrentCamera :: Camera).CFrame.Position
	local base = CFrame.lookAt(start, stop)
	local toCamera = base:PointToObjectSpace(root.CFrame:PointToObjectSpace(camera))
	return base * CFrame.Angles(0, 0, math.atan2(-toCamera.X, toCamera.Y))
end

-- Shows the slash of one attack of the combo on a character. speed is how fast the attack's clip plays until it hits.
-- Returns the function that removes the slash at once; it does nothing when the slash is over.
function SlashView.play(root: BasePart, attack: number, speed: number): () -> ()
	local shape = (Config.shapes :: { any })[attack] :: Shape?
	if not shape then
		return function() end
	end
	local pool = free[shape.kind]
	local slash = pool and table.remove(pool) or build(shape.kind)
	slash.shape = shape
	slash.root = root
	slash.frame = frameOf(shape, root)
	slash.settled = false
	slash.scratchPoints = nil
	slash.life = math.max(
		SlashShape.longestLife(slash.ribbons, Config.timing),
		Config.timing.reveal + math.max(Config.slivers.life, Config.light.fade)
	)
	slash.anchor.CFrame = root.CFrame
	slash.anchor.Parent = Workspace
	local stopped = false
	EffectLoop.add(function(sinceStart)
		local time = SwingTiming.clipTime(sinceStart, Config.timing.reveal, speed)
		if stopped or time >= slash.life then
			release(slash)
			return false
		end
		update(slash, time)
		return true
	end)
	return function()
		stopped = true
	end
end

return SlashView
