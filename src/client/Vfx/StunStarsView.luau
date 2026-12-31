--!strict
-- Stars circling the head of every stunned player and enemy, for as long as the server's attribute on the model says.
-- Built in code and reused, like GuardSparkView. StunStarsShape has the shapes over time.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.StunVfx)
local EnemyConfig = require(ReplicatedStorage.Shared.Config.Enemy)
local StunConfig = require(ReplicatedStorage.Shared.Config.Stun)
local BeamStrip = require(script.Parent.BeamStrip)
local EffectLoop = require(script.Parent.EffectLoop)
local StunStarsShape = require(script.Parent.StunStarsShape)

local StunStarsView = {}

local SPIKES = 5

type Strip = BeamStrip.Strip
type Star = { backdrop: { Strip }, form: { Strip }, core: { Strip }, trail: Strip, speck: { Strip } }
type Effect = { anchor: Part, stars: { Star }, light: PointLight }

local free: { Effect } = {}
local showing: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function strips(anchor: Part, look: BeamStrip.Look, count: number): { Strip }
	local made = table.create(count)
	for index = 1, count do
		made[index] = BeamStrip.new(anchor, look, 1, 1)
	end
	return made
end

local function build(): Effect
	local anchor = BeamStrip.newAnchor("StunStars") -- faces the camera
	local stars = {}
	for index = 1, Config.stars do
		stars[index] = {
			backdrop = strips(anchor, Config.backdrop.look, SPIKES),
			form = strips(anchor, Config.form.look, SPIKES),
			core = strips(anchor, Config.core.look, 2),
			trail = BeamStrip.new(anchor, Config.trail.look, 4, 2, true),
			speck = strips(anchor, Config.specks.look, 2),
		}
	end
	local light = Instance.new("PointLight")
	light.Color = Config.light.color
	light.Range = Config.light.range
	light.Shadows = false
	light.Parent = anchor
	return { anchor = anchor, stars = stars, light = light }
end

-- A straight piece in the anchor's plane, from middle out along angle, with a width at each end
local function line(
	strip: Strip,
	middle: Vector3,
	angle: number,
	from: number,
	to: number,
	fromWidth: number,
	toWidth: number
)
	local along = Vector3.new(math.cos(angle), math.sin(angle), 0)
	local across = Vector3.new(-along.Y, along.X, 0)
	strip.points[1].CFrame = CFrame.fromMatrix(middle + along * from, along, across)
	strip.points[2].CFrame = CFrame.fromMatrix(middle + along * to, along, across)
	BeamStrip.draw(strip, { fromWidth, toWidth })
end

-- A spike for each strip, torn off the middle by a share of its length
local function spikes(made: { Strip }, middle: Vector3, turned: number, size: number, width: number, torn: number)
	local off = size * torn
	for index, strip in made do
		local angle = turned + index / #made * math.pi * 2
		line(strip, middle, angle, off, off + size * (1 - torn * 0.5), width * (1 - torn), 0)
	end
end

-- Two short lines crossing, each pointed at both ends
local function cross(made: { Strip }, middle: Vector3, turned: number, size: number, width: number)
	for index, strip in made do
		local angle = turned + index * math.pi / 2
		line(strip, middle, angle, -size, size, width, width)
	end
end

local function hideAll(effect: Effect)
	for _, star in effect.stars do
		for _, group in { star.backdrop, star.form, star.core, star.speck } do
			for _, strip in group do
				BeamStrip.hide(strip)
			end
		end
		BeamStrip.hide(star.trail)
	end
	effect.light.Enabled = false
end

local function draw(effect: Effect, centre: Vector3, elapsed: number, size: number, torn: number)
	local frame = effect.anchor.CFrame
	local function onCircle(angle: number, lift: number): Vector3
		local at = centre + Vector3.new(math.cos(angle) * Config.radius, lift, math.sin(angle) * Config.radius)
		return frame:PointToObjectSpace(at)
	end
	for index, star in effect.stars do
		local angle = StunStarsShape.angle(index, Config.stars, elapsed, Config.turns)
		local lift = math.sin(angle) * Config.bob
		local middle = onCircle(angle, lift)
		local turned = math.pi / 2 + math.rad(Config.spin) * elapsed + index
		local form, backdrop, core = Config.form, Config.backdrop, Config.core
		local wide = backdrop.scale
		spikes(star.backdrop, middle, turned, form.size * size * wide, form.width * size * wide, torn)
		spikes(star.form, middle, turned, form.size * size, form.width * size, torn)
		cross(star.core, middle, turned, core.size * size * (1 - torn), core.width * size * (1 - torn))

		local trail = star.trail
		local pieces = #trail.beams
		local widths = table.create(pieces + 1)
		-- It wears away from its far end as the stars break apart
		local span = math.rad(Config.trail.span) * (1 - torn)
		for step = 0, pieces do
			local behind = angle - span * (1 - step / pieces)
			local point = onCircle(behind, math.sin(behind) * Config.bob)
			local nextPoint = onCircle(behind + 0.05, math.sin(behind + 0.05) * Config.bob)
			local tangent = (nextPoint - point).Unit
			-- Seen end on, the circle's way has no side of its own in the anchor's plane
			local side = tangent:Cross(Vector3.zAxis)
			side = if side.Magnitude > 0.01 then side.Unit else Vector3.yAxis
			trail.points[step + 1].CFrame = CFrame.fromMatrix(point, tangent, side)
			widths[step + 1] = Config.trail.width * size * step / pieces
		end
		BeamStrip.draw(trail, widths)

		local specks = Config.specks
		local shine = StunStarsShape.twinkle(index, elapsed, specks.twinkles) * size
		local between = angle + math.pi / Config.stars
		local speckLift = (if index % 2 == 0 then 1 else -1) * specks.scatter
		cross(star.speck, onCircle(between, speckLift), 0, specks.size * shine, specks.width * shine)
	end
	effect.light.Brightness = Config.light.brightness * size
	effect.light.Enabled = true
end

local function secondsLeft(model: Model): number
	local untilTime = model:GetAttribute(StunConfig.untilAttribute)
	return if type(untilTime) == "number" then untilTime - Workspace:GetServerTimeNow() else 0
end

-- The head of a living character that is in the world, or nil
local function headOf(model: Model): BasePart?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local head = model:FindFirstChild("Head")
	if not model:IsDescendantOf(Workspace) or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return if head and head:IsA("BasePart") then head else nil
end

local function show(model: Model)
	if showing[model] or secondsLeft(model) <= 0 then
		return
	end
	showing[model] = true
	local effect = table.remove(free) or build()

	-- The end is read every frame, so that a longer stun on top of this one carries the same stars on
	EffectLoop.add(function(elapsed)
		local head = headOf(model)
		local left = secondsLeft(model)
		if not head or left <= 0 then
			hideAll(effect)
			effect.anchor.Parent = nil
			table.insert(free, effect)
			showing[model] = nil
			return false
		end
		local camera = Workspace.CurrentCamera
		local centre = head.Position + Vector3.yAxis * Config.height
		if not camera or (camera.CFrame.Position - centre).Magnitude > Config.maxDistance then
			hideAll(effect)
			return true
		end
		effect.anchor.CFrame = CFrame.lookAt(centre, camera.CFrame.Position)
		effect.anchor.Parent = Workspace
		local size, torn = StunStarsShape.life(elapsed, left, Config.growTime, Config.tearTime)
		draw(effect, centre, elapsed, size, torn)
		return true
	end)
end

local function watch(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	instance:GetAttributeChangedSignal(StunConfig.untilAttribute):Connect(function()
		show(instance)
	end)
	show(instance)
end

function StunStarsView.start()
	local function watchPlayer(player: Player)
		player.CharacterAdded:Connect(watch)
		if player.Character then
			watch(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	CollectionService:GetInstanceAddedSignal(EnemyConfig.tag):Connect(watch)
	for _, instance in CollectionService:GetTagged(EnemyConfig.tag) do
		watch(instance)
	end
end

return StunStarsView
