--!strict
-- Draws the sparks where the defender's blade meets a blow: a star, sparks and embers that bounce on the ground, a
-- broken ring on a parry and a light. GuardShape has the shapes over time. Built in code and reused, like HitView.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.GuardVfx)
local SwordConfig = require(ReplicatedStorage.Shared.Config.AttackVfx).glint
local BeamStrip = require(script.Parent.BeamStrip)
local EffectLoop = require(script.Parent.EffectLoop)
local GuardShape = require(script.Parent.GuardShape)
local Strokes = require(script.Parent.Strokes)

local GuardSparkView = {}

type Spark = { pair: Strokes.Pair, settings: any, velocity: Vector3, life: number }

type Burst = {
	anchor: Part, -- faces the camera
	core: { Strokes.Pair },
	sparks: { Spark },
	ring: Strokes.Ring?,
	light: PointLight,
}

local free: { [string]: { Burst } } = {}
local random = Random.new()

local function build(kind: any): Burst
	local anchor = BeamStrip.newAnchor("GuardSparks")
	local core = {}
	for index = 1, kind.core.points do
		core[index] = Strokes.newPair(anchor, kind.core.style, 2, 1)
	end
	local sparks: { Spark } = {}
	for _, settings in { kind.sparks, kind.embers } do
		for _ = 1, settings.count do
			local pair = Strokes.newPair(anchor, settings.style, 4, 1, true)
			table.insert(sparks, { pair = pair, settings = settings, velocity = Vector3.zero, life = 0 })
		end
	end
	local light = Instance.new("PointLight")
	light.Color = kind.light.color
	light.Range = kind.light.range
	light.Shadows = false
	light.Parent = anchor
	return {
		anchor = anchor,
		core = core,
		sparks = sparks,
		ring = if kind.ring then Strokes.newRing(anchor, kind.ring, kind.ring.style, kind.ring.pieces) else nil,
		light = light,
	}
end

-- Where the blow lands on the defender's sword
local function contact(defender: Model, root: BasePart, attacker: BasePart): Vector3
	local sword = defender:FindFirstChild(SwordConfig.sword)
	if not sword or not sword:IsA("BasePart") then
		local towards = (attacker.Position - root.Position) * Vector3.new(1, 0, 1)
		towards = if towards.Magnitude > 0.01 then towards.Unit else root.CFrame.LookVector
		return root.Position + towards * Config.fallback.forward + Vector3.yAxis * Config.fallback.up
	end
	local base = sword.Position
	local blade = sword.CFrame * SwordConfig.tip - base
	local to = attacker.Position - base
	local along = GuardShape.alongBlade(blade.X, blade.Y, blade.Z, to.X, to.Y, to.Z, Config.blade.from, Config.blade.to)
	return base + blade * along
end

local function findFloor(origin: Vector3, defender: Model, attacker: BasePart): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { defender, attacker.Parent :: Instance }
	params.RespectCanCollide = true
	local result = Workspace:Raycast(origin, -Vector3.yAxis * Config.floor.reach, params)
	return if result then result.Position.Y else -math.huge
end

local function hideAll(burst: Burst)
	for _, pair in burst.core do
		Strokes.hidePair(pair)
	end
	for _, spark in burst.sparks do
		Strokes.hidePair(spark.pair)
	end
	if burst.ring then
		for _, pair in burst.ring.arcs do
			Strokes.hidePair(pair)
		end
	end
	burst.light.Enabled = false
end

local function drawSpark(burst: Burst, spark: Spark, origin: Vector3, floor: number, time: number)
	local settings = spark.settings
	local progress = time / spark.life
	if progress >= 1 then
		Strokes.hidePair(spark.pair)
		return
	end
	local tail = math.max(time - settings.trail, 0)
	local widths = GuardShape.widths(progress)
	for index = 1, 5 do
		local at = tail + (time - tail) * (index - 1) / 4
		local travel = GuardShape.travel(at, settings.drag)
		local height = GuardShape.height(origin.Y, spark.velocity.Y, settings.gravity, at, floor, Config.floor.bounce)
		local point = Vector3.new(origin.X + spark.velocity.X * travel, height, origin.Z + spark.velocity.Z * travel)
		Strokes.place(spark.pair, index, burst.anchor.CFrame:ToObjectSpace(CFrame.new(point)))
		widths[index] *= settings.width
	end
	Strokes.drawPair(spark.pair, widths, settings.style.darkScale)
end

-- Shows the burst of one outcome, "block" or "parry", on the defender's blade
function GuardSparkView.play(defender: Model, root: BasePart, attacker: BasePart, outcome: string)
	local kind = (Config.kinds :: any)[outcome]
	local camera = Workspace.CurrentCamera
	if not kind or not camera or (camera.CFrame.Position - root.Position).Magnitude > Config.maxDistance then
		return
	end
	local origin = contact(defender, root, attacker)
	local floor = findFloor(origin, defender, attacker)

	local pool = free[outcome] or {}
	free[outcome] = pool
	local burst = table.remove(pool) or build(kind)
	local function faceCamera()
		burst.anchor.CFrame = CFrame.lookAt(origin, (Workspace.CurrentCamera :: Camera).CFrame.Position)
	end
	faceCamera()
	burst.anchor.Parent = Workspace

	local towards = (attacker.Position - origin) * Vector3.new(1, 0, 1)
	towards = if towards.Magnitude > 0.01 then towards.Unit else root.CFrame.LookVector
	local aim = (Vector3.yAxis * Config.aim.up + towards * Config.aim.toAttacker).Unit
	local life = math.max(kind.core.life, kind.light.fade, if kind.ring then kind.ring.life else 0)
	for _, spark in burst.sparks do
		local settings = spark.settings
		local turn = CFrame.Angles(0, 0, random:NextNumber(0, math.pi * 2))
			* CFrame.Angles(math.rad(random:NextNumber(0, settings.spread)), 0, 0)
		local direction = (CFrame.lookAlong(Vector3.zero, aim) * turn).LookVector
		spark.velocity = direction * random:NextNumber(settings.speed.min, settings.speed.max)
		spark.life = random:NextNumber(settings.life.min, settings.life.max)
		life = math.max(life, spark.life)
	end
	local turned = random:NextNumber(0, math.pi)

	EffectLoop.add(function(time)
		if time >= life then
			hideAll(burst)
			burst.anchor.Parent = nil
			table.insert(pool, burst)
			return false
		end
		faceCamera()

		local core = time / kind.core.life
		for index, pair in burst.core do
			if core < 1 then
				-- Every other line is shorter, so that it reads as a star
				local length = kind.core.length * (if index % 2 == 0 then 0.6 else 1) * (1 - core * core)
				local angle = turned + index / #burst.core * math.pi
				local width = kind.core.width * (1 - core)
				Strokes.drawLine(pair, angle, -length, length, width, kind.core.style.darkScale)
			else
				Strokes.hidePair(pair)
			end
		end
		for _, spark in burst.sparks do
			drawSpark(burst, spark, origin, floor, time)
		end
		if burst.ring then
			Strokes.drawRing(burst.ring, time, 1)
		end
		local dim = math.clamp(time / kind.light.fade, 0, 1)
		burst.light.Brightness = kind.light.brightness * (1 - dim)
		burst.light.Enabled = dim < 1
		return true
	end)
end

return GuardSparkView
