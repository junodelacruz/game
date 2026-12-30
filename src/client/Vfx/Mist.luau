--!strict
-- Bursts of soft, realistic mist: particles that slow down, spread and thin out to nothing. A darker layer behind
-- gives it depth. Meant for smoke and for dust.

local Workspace = game:GetService("Workspace")

local BeamStrip = require(script.Parent.BeamStrip)

local Mist = {}

type Key = { at: number, value: number }

export type Layer = {
	count: number,
	color: Color3,
	size: { Key }, -- studs across, over a particle's life
	transparency: { Key },
	life: NumberRange,
	speed: NumberRange,
	spread: number, -- degrees off the direction
	drag: number,
	rise: number, -- studs per second squared
	zOffset: number,
}

export type Settings = { texture: string, layers: { Layer } }

type Burst = { anchor: Part, emitters: { ParticleEmitter } }

local free: { [Settings]: { Burst } } = {}

local function sequence(keys: { Key }, scale: number): NumberSequence
	local points = table.create(#keys)
	for index, key in keys do
		points[index] = NumberSequenceKeypoint.new(key.at, key.value * scale)
	end
	return NumberSequence.new(points)
end

local function build(settings: Settings): Burst
	local anchor = BeamStrip.newAnchor("Mist")
	local source = Instance.new("Attachment")
	source.Parent = anchor
	local emitters = {}
	for index, layer in settings.layers do
		local emitter = Instance.new("ParticleEmitter")
		emitter.Enabled = false -- only bursts
		emitter.Texture = settings.texture
		emitter.Color = ColorSequence.new(layer.color)
		emitter.Transparency = sequence(layer.transparency, 1)
		emitter.Lifetime = layer.life
		emitter.SpreadAngle = Vector2.new(layer.spread, layer.spread)
		emitter.Drag = layer.drag
		emitter.Acceleration = Vector3.yAxis * layer.rise
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-50, 50)
		emitter.LightEmission = 0
		emitter.LightInfluence = 0.6
		emitter.ZOffset = layer.zOffset
		emitter.EmissionDirection = Enum.NormalId.Front
		emitter.Parent = source
		emitters[index] = emitter
	end
	return { anchor = anchor, emitters = emitters }
end

function Mist.burst(origin: Vector3, direction: Vector3, settings: Settings, scale: number)
	local pool = free[settings] or {}
	free[settings] = pool
	local burst = table.remove(pool) or build(settings)
	local up = if math.abs(direction.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	burst.anchor.CFrame = CFrame.lookAlong(origin, direction, up)
	burst.anchor.Parent = Workspace

	local longest = 0
	for index, layer in settings.layers do
		local emitter = burst.emitters[index]
		emitter.Size = sequence(layer.size, scale)
		emitter.Speed = NumberRange.new(layer.speed.Min * scale, layer.speed.Max * scale)
		emitter:Emit(layer.count)
		longest = math.max(longest, layer.life.Max)
	end
	task.delay(longest + 0.1, function()
		burst.anchor.Parent = nil
		table.insert(pool, burst)
	end)
end

return Mist
