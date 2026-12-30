--!strict
-- A glint on the sword's tip while an attack winds up: a star, then a circle with a cross in it that opens, breaks and
-- fades. It follows the tip.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.AttackVfx).glint
local BeamStrip = require(script.Parent.BeamStrip)
local EffectLoop = require(script.Parent.EffectLoop)
local HitShape = require(script.Parent.HitShape)
local Strokes = require(script.Parent.Strokes)

local GlintView = {}

type Glint = {
	anchor: Part, -- faces the camera
	star: { Strokes.Pair },
	cross: { Strokes.Pair },
	flecks: { Strokes.Pair },
	ring: Strokes.Ring,
	light: PointLight,
}

local free: { Glint } = {}
local random = Random.new()

local function newPairs(anchor: Part, settings: any): { Strokes.Pair }
	local pairs = table.create(settings.count)
	for index = 1, settings.count do
		pairs[index] = Strokes.newPair(anchor, settings, 2, 1)
	end
	return pairs
end

local function build(): Glint
	local anchor = BeamStrip.newAnchor("Glint")
	local light = Instance.new("PointLight")
	light.Color = Config.light.color
	light.Range = Config.light.range
	light.Shadows = false
	light.Parent = anchor
	return {
		anchor = anchor,
		star = newPairs(anchor, Config.star),
		cross = newPairs(anchor, Config.cross),
		flecks = newPairs(anchor, Config.flecks),
		ring = Strokes.newRing(anchor, Config.ring, Config.ring, Config.ring.pieces),
		light = light,
	}
end

local function hideAll(glint: Glint)
	for _, group in { glint.star, glint.cross, glint.flecks, glint.ring.arcs } do
		for _, pair in group do
			Strokes.hidePair(pair)
		end
	end
	glint.light.Enabled = false
end

local function drawStar(glint: Glint, time: number, scale: number)
	local settings = Config.star
	local progress = time / settings.life
	for index, pair in glint.star do
		if progress >= 1 then
			Strokes.hidePair(pair)
			continue
		end
		-- Upright and level, with the level line shorter
		local length = settings.length * scale * (if index % 2 == 0 then 0.6 else 1) * (1 - progress * progress)
		local angle = math.pi / 2 + (index - 1) / #glint.star * math.pi
		Strokes.drawLine(pair, angle, -length, length, settings.width * scale * (1 - progress), settings.darkScale)
	end
end

-- The cross turns inside the circle, and its lines come apart in the middle as they fade
local function drawCross(glint: Glint, time: number, scale: number, turned: number)
	local settings = Config.cross
	local progress = (time - settings.delay) / settings.life
	for index, pair in glint.cross do
		if progress <= 0 or progress >= 1 then
			Strokes.hidePair(pair)
			continue
		end
		-- Four lines out of the middle, one for each arm
		local angle = turned + index / #glint.cross * math.pi * 2 + math.rad(settings.turn) * HitShape.easeOut(progress)
		local stop = settings.length * scale * HitShape.easeOut(progress * 3)
		local start = stop * math.clamp((progress - 0.35) / 0.65, 0, 1)
		Strokes.drawLine(pair, angle, start, stop, settings.width * scale * (1 - progress) ^ 0.5, settings.darkScale)
	end
end

local function drawFlecks(glint: Glint, time: number, scale: number, angles: { number })
	local settings = Config.flecks
	local progress = time / settings.life
	for index, pair in glint.flecks do
		if progress >= 1 then
			Strokes.hidePair(pair)
			continue
		end
		local middle = (settings.from + (settings.to - settings.from) * HitShape.easeOut(progress)) * scale
		local half = settings.length * scale * (1 - progress) / 2
		Strokes.drawLine(
			pair,
			angles[index],
			middle - half,
			middle + half,
			settings.width * scale * (1 - progress),
			settings.darkScale
		)
	end
end

-- Shows the glint of one attack of the combo on a sword
function GlintView.play(sword: BasePart, attack: number)
	local scale = Config.scales[attack]
	if not scale then
		return
	end
	local glint = table.remove(free) or build()
	glint.anchor.Parent = Workspace

	local turned = math.pi / 4 + math.rad(random:NextNumber(-10, 10))
	local angles = table.create(#glint.flecks)
	for index in glint.flecks do
		angles[index] = (index + random:NextNumber(-0.3, 0.3)) / #glint.flecks * math.pi * 2
	end
	local life = math.max(Config.star.life, Config.cross.delay + Config.cross.life, Config.ring.life)

	EffectLoop.add(function(sinceStart)
		local time = sinceStart - Config.delay
		local camera = Workspace.CurrentCamera
		if time >= life or not camera or not sword:IsDescendantOf(Workspace) then
			hideAll(glint)
			glint.anchor.Parent = nil
			table.insert(free, glint)
			return false
		elseif time < 0 then
			return true
		end
		glint.anchor.CFrame = CFrame.lookAt(sword.CFrame * Config.tip, camera.CFrame.Position)
		drawStar(glint, time, scale)
		drawCross(glint, time, scale, turned)
		drawFlecks(glint, time, scale, angles)
		Strokes.drawRing(glint.ring, time, scale)
		local dim = math.clamp(time / Config.light.fade, 0, 1)
		glint.light.Brightness = Config.light.brightness * scale * (1 - dim)
		glint.light.Enabled = dim < 1
		return true
	end)
end

return GlintView
