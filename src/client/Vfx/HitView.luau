--!strict
-- Draws the flash where an attack lands: star, spikes, rings, sparks, smoke, a ring on the ground and a light.
-- HitShape has the shapes over time. Built in code and reused, like SlashView.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.AttackVfx).hit
local BeamStrip = require(script.Parent.BeamStrip)
local EffectLoop = require(script.Parent.EffectLoop)
local HitShape = require(script.Parent.HitShape)
local Mist = require(script.Parent.Mist)
local Strokes = require(script.Parent.Strokes)

local HitView = {}

type Pair = Strokes.Pair
type Ring = Strokes.Ring

type Hit = {
	anchor: Part, -- faces the camera
	core: { Pair },
	spikes: { { pair: Pair, angle: number, length: number } },
	rings: { Ring },
	ground: Part,
	groundRing: Ring,
	sparks: { { pair: Pair, velocity: Vector3, life: number } },
	light: PointLight,
}

local free: { Hit } = {}
local random = Random.new()

local function build(): Hit
	local anchor = BeamStrip.newAnchor("Hit")
	local ground = BeamStrip.newAnchor("HitGround")
	local core, spikes, rings, sparks = {}, {}, {}, {}
	for index = 1, Config.core.points do
		core[index] = Strokes.newPair(anchor, Config.core, 2, 1)
	end
	for index = 1, Config.spikes.count do
		spikes[index] = { pair = Strokes.newPair(anchor, Config.spikes, 2, 1), angle = 0, length = 0 }
	end
	for index, ring in Config.rings.list do
		rings[index] = Strokes.newRing(anchor, ring, Config.rings, Config.rings.pieces)
	end
	for index = 1, Config.sparks.count do
		sparks[index] = { pair = Strokes.newPair(anchor, Config.sparks, 1, 1, true), velocity = Vector3.zero, life = 0 }
	end
	local light = Instance.new("PointLight")
	light.Color = Config.light.color
	light.Range = Config.light.range
	light.Shadows = false
	light.Parent = anchor
	return {
		anchor = anchor,
		core = core,
		spikes = spikes,
		rings = rings,
		ground = ground,
		groundRing = Strokes.newRing(ground, Config.ground.ring, Config.ground, Config.rings.pieces),
		sparks = sparks,
		light = light,
	}
end

local function drawSparks(hit: Hit, origin: Vector3, time: number, scale: number)
	local settings = Config.sparks
	local gravity = Vector3.yAxis * -settings.gravity / 2
	for _, spark in hit.sparks do
		local progress = time / spark.life
		if progress >= 1 then
			Strokes.hidePair(spark.pair)
			continue
		end
		local before = math.max(time - settings.length, 0)
		local back = CFrame.new(origin + spark.velocity * before + gravity * before * before)
		local front = CFrame.new(origin + spark.velocity * time + gravity * time * time)
		Strokes.place(spark.pair, 1, hit.anchor.CFrame:ToObjectSpace(back))
		Strokes.place(spark.pair, 2, hit.anchor.CFrame:ToObjectSpace(front))
		Strokes.drawPair(spark.pair, { 0, settings.width * scale * (1 - progress) }, settings.darkScale)
	end
end

local function hideAll(hit: Hit)
	for _, pair in hit.core do
		Strokes.hidePair(pair)
	end
	for _, spike in hit.spikes do
		Strokes.hidePair(spike.pair)
	end
	for _, ring in hit.rings do
		for _, pair in ring.arcs do
			Strokes.hidePair(pair)
		end
	end
	for _, pair in hit.groundRing.arcs do
		Strokes.hidePair(pair)
	end
	for _, spark in hit.sparks do
		Strokes.hidePair(spark.pair)
	end
	hit.light.Enabled = false
end

-- Lays the ground ring's part flat under the target. False if the ground is too far down.
local function placeGround(ground: Part, target: BasePart, attacker: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { target.Parent :: Instance, attacker.Parent :: Instance }
	params.RespectCanCollide = true
	local result = Workspace:Raycast(target.Position, -Vector3.yAxis * Config.ground.reach, params)
	if not result then
		return false
	end
	local position = result.Position + result.Normal * Config.ground.lift
	-- Its Z axis, which the ring turns around, points up from the ground
	ground.CFrame = CFrame.lookAlong(position, -result.Normal, Vector3.xAxis)
	return true
end

local function longestLife(): number
	local longest = math.max(Config.core.life, Config.spikes.life, Config.sparks.life.max, Config.ground.ring.life)
	for _, ring in Config.rings.list do
		longest = math.max(longest, ring.life)
	end
	return longest
end

-- Shows a hit on the target by one attack of the combo. pushed is the way it goes instead of that attack's own.
function HitView.play(target: BasePart, attacker: BasePart, attack: number, pushed: Vector3?)
	local settings = Config.attacks[attack]
	if not settings then
		return
	end
	local scale = settings.scale
	local push = attacker.CFrame:VectorToWorldSpace(pushed or settings.push).Unit
	local toAttacker = (attacker.Position - target.Position) * Vector3.new(1, 0, 1)
	toAttacker = if toAttacker.Magnitude > 0.01 then toAttacker.Unit else -attacker.CFrame.LookVector
	local origin = target.Position + toAttacker * Config.towardAttacker + Vector3.yAxis * Config.height

	local hit = table.remove(free) or build()
	local function faceCamera()
		hit.anchor.CFrame = CFrame.lookAt(origin, (Workspace.CurrentCamera :: Camera).CFrame.Position)
	end
	faceCamera()
	hit.anchor.Parent = Workspace

	local flat = hit.anchor.CFrame:VectorToObjectSpace(push)
	local pushAngle = math.atan2(flat.Y, flat.X)
	-- A push away from the camera has no direction on screen
	local sideways = math.min(Vector2.new(flat.X, flat.Y).Magnitude, 1)
	for index, spike in hit.spikes do
		spike.angle = (index + random:NextNumber(-0.3, 0.3)) / #hit.spikes * math.pi * 2
		local along = math.abs(math.cos(spike.angle - pushAngle)) ^ 3 * sideways
		local length = random:NextNumber(Config.spikes.length.min, Config.spikes.length.max)
		spike.length = length * (1 + Config.spikes.stretch * along) * scale
	end
	for _, spark in hit.sparks do
		local turn = CFrame.Angles(0, 0, random:NextNumber(0, math.pi * 2))
			* CFrame.Angles(math.rad(random:NextNumber(0, Config.sparks.spread)), 0, 0)
		local direction = (CFrame.lookAlong(Vector3.zero, push) * turn).LookVector
		spark.velocity = direction * random:NextNumber(Config.sparks.speed.min, Config.sparks.speed.max) * scale
		spark.life = random:NextNumber(Config.sparks.life.min, Config.sparks.life.max)
	end
	local turned = random:NextNumber(0, math.pi)
	local grounded = placeGround(hit.ground, target, attacker)
	hit.ground.Parent = if grounded then Workspace else nil

	local life = longestLife()
	EffectLoop.add(function(time)
		if time >= life then
			hideAll(hit)
			hit.anchor.Parent, hit.ground.Parent = nil, nil
			table.insert(free, hit)
			return false
		end
		faceCamera()

		local core = time / Config.core.life
		for index, pair in hit.core do
			if core < 1 then
				local reach = Config.core.length * scale * HitShape.easeOut(core * 4) * (1 - core * core)
				-- Every other point is shorter, so that it reads as a star
				local length = if index % 2 == 0 then reach * 0.6 else reach
				local angle = turned + index / #hit.core * math.pi
				local width = Config.core.width * scale * (1 - core)
				Strokes.drawLine(pair, angle, -length, length, width, Config.core.darkScale)
			else
				Strokes.hidePair(pair)
			end
		end

		local spiked = time / Config.spikes.life
		for _, spike in hit.spikes do
			if spiked < 1 then
				local from, to, width = HitShape.spike(spiked)
				local thickness = Config.spikes.width * scale * width
				local length = spike.length
				Strokes.drawLine(
					spike.pair,
					spike.angle,
					from * length,
					to * length,
					thickness,
					Config.spikes.darkScale
				)
			else
				Strokes.hidePair(spike.pair)
			end
		end

		for _, ring in hit.rings do
			Strokes.drawRing(ring, time, scale)
		end
		if grounded then
			Strokes.drawRing(hit.groundRing, time, scale)
		end
		drawSparks(hit, origin, time, scale)

		local dim = math.clamp(time / Config.light.fade, 0, 1)
		hit.light.Brightness = Config.light.brightness * scale * (1 - dim)
		hit.light.Enabled = dim < 1
		return true
	end)
	Mist.burst(origin, push, Config.smoke, scale)
end

return HitView
