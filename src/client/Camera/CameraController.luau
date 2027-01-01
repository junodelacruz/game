--!strict
-- The only code that moves the camera. Each camera mode says what it wants to see; the active mode's view is
-- shown, and every switch glides from wherever the camera is at that moment.
--
-- To add a mode: register it with a name, then call setMode when it should take over.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local CameraShake = require(script.Parent.CameraShake)
local GlideLogic = require(script.Parent.GlideLogic)
local LocalVisibility = require(script.Parent.LocalVisibility)
local ScreenPunch = require(script.Parent.ScreenPunch)
local ViewProbe = require(script.Parent.ViewProbe)

local CameraController = {}

-- A view never tilts sideways, so yaw and pitch (radians) describe every direction.
-- Turning them separately keeps the horizon level during a glide.
export type View = {
	position: Vector3,
	yaw: number,
	pitch: number,
	fieldOfView: number, -- degrees
}

export type Mode = {
	-- Called every frame while active. Nil keeps the camera where it is.
	update: (deltaTime: number) -> View?,
	-- Called when the mode becomes active or stops being active
	setActive: ((active: boolean) -> ())?,
}

type Glide = {
	from: View,
	arc: GlideLogic.Vec,
	elapsed: number,
	yawDelta: number,
}

-- Straight pieces used to check a curved path
local PATH_PIECES = 10
-- One thing that cannot be made transparent is worse than any number of things that can
local TERRAIN_COST = 1000

local modes: { [string]: Mode } = {}
local activeName: string? = nil
local shown: View? = nil -- what the camera shows now
local glide: Glide? = nil
local glideRequested = false

local function toVec(vector: Vector3): GlideLogic.Vec
	return { x = vector.X, y = vector.Y, z = vector.Z }
end

local function pathPoint(from: Vector3, to: Vector3, arc: GlideLogic.Vec, alpha: number): Vector3
	local point = GlideLogic.position(toVec(from), toVec(to), arc, alpha)
	return Vector3.new(point.x, point.y, point.z)
end

-- The first path that touches nothing. If there is none, the best one, and what it goes through is faded.
local function choosePath(from: Vector3, to: Vector3): GlideLogic.Vec
	local arcs = GlideLogic.arcs(toVec(from), toVec(to), Config)
	local costs: { number } = {}
	local blockers: { { Instance } } = {}
	for i, arc in arcs do
		local probe = ViewProbe.new({})
		local previous = from
		for piece = 1, PATH_PIECES do
			local point = pathPoint(from, to, arc, piece / PATH_PIECES)
			ViewProbe.sweep(probe, previous, point, Config.pathRadius)
			previous = point
		end
		costs[i] = #probe.blockers + (if probe.terrain then TERRAIN_COST else 0)
		blockers[i] = probe.blockers
		if costs[i] == 0 then
			break
		end
	end

	local best = GlideLogic.cheapest(costs)
	LocalVisibility.set("glide", blockers[best], Config.fadedTransparency, false)
	return arcs[best]
end

local function endGlide()
	glide = nil
	LocalVisibility.set("glide", {}, 0, false)
end

local function stepGlide(current: Glide, target: View, deltaTime: number): View
	current.elapsed += deltaTime
	local alpha = GlideLogic.progress(current.elapsed, Config.glideTime, Config.glideEasing)
	local from = current.from
	-- The target can move during the glide, such as when the player runs off
	current.yawDelta = GlideLogic.turnDelta(from.yaw, target.yaw, current.yawDelta)
	if current.elapsed >= Config.glideTime then
		endGlide()
		return target
	end
	return {
		position = pathPoint(from.position, target.position, current.arc, alpha),
		yaw = from.yaw + current.yawDelta * alpha,
		pitch = from.pitch + (target.pitch - from.pitch) * alpha,
		fieldOfView = from.fieldOfView + (target.fieldOfView - from.fieldOfView) * alpha,
	}
end

local function nextView(target: View, deltaTime: number): View
	local from = shown
	if glideRequested then
		glideRequested = false
		-- Nothing is shown before the very first view, so there is nothing to glide from
		if from then
			glide = {
				from = from,
				arc = choosePath(from.position, target.position),
				elapsed = 0,
				yawDelta = GlideLogic.turnDelta(from.yaw, target.yaw),
			}
		end
	end
	return if glide then stepGlide(glide, target, deltaTime) else target
end

local function update(deltaTime: number)
	local mode = activeName and modes[activeName]
	if not mode then
		return
	end
	local target = mode.update(deltaTime)
	if target then
		shown = nextView(target, deltaTime)
	end

	local view = shown
	local camera = workspace.CurrentCamera
	if not view or not camera then
		return
	end
	-- Set every frame because Roblox can reset these, for example on respawn
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = view.fieldOfView + ScreenPunch.fieldOfView()
	local direction = CFrame.fromOrientation(view.pitch, view.yaw, 0)
	camera.CFrame = CFrame.new(view.position) * direction * CameraShake.offset()
end

function CameraController.register(name: string, mode: Mode)
	modes[name] = mode
end

-- Glide from the current picture to whatever the active mode shows next.
-- A mode calls this itself when it is about to jump to a different view.
function CameraController.glide()
	glideRequested = true
end

function CameraController.getMode(): string?
	return activeName
end

function CameraController.setMode(name: string)
	local mode = assert(modes[name], `unknown camera mode "{name}"`)
	if name == activeName then
		return
	end
	local previous = activeName and modes[activeName]
	activeName = name
	if previous and previous.setActive then
		previous.setActive(false)
	end
	if mode.setActive then
		mode.setActive(true)
	end
	CameraController.glide()
end

function CameraController.start()
	-- Just after the Camera priority, so this runs after input and the default camera step
	RunService:BindToRenderStep("CameraController", Enum.RenderPriority.Camera.Value + 1, update)
end

return CameraController
