--!strict
-- The camera mode of a finisher, on the attacker's own screen. CameraController glides in and back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Finisher)
local CameraController = require(script.Parent.Parent.Camera.CameraController)
local FinisherShot = require(script.Parent.FinisherShot)

local FinisherCamera = {}

local MODE = "finisher"

type Scene = { from: Vector3, forward: Vector3, side: number, startedAt: number }

local scene: Scene? = nil
local previous: string? = nil

local function view(current: Scene, side: number, progress: number): CameraController.View
	local settings = Config.camera
	local from, forward = current.from, current.forward
	local shot =
		FinisherShot.at(from.X, from.Y, from.Z, forward.X, forward.Z, Config.distance, side, progress, settings)
	return {
		position = Vector3.new(shot.x, shot.y, shot.z),
		yaw = shot.yaw,
		pitch = shot.pitch,
		fieldOfView = settings.fieldOfView,
	}
end

-- A wall between the fighters and the camera would hide them
local function isHidden(current: Scene, side: number, ignore: { Instance }): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local at = current.from + current.forward * Config.distance / 2
	return Workspace:Raycast(at, view(current, side, 0).position - at, params) ~= nil
end

-- from is where the attacker stands, forward the flat way to the enemy, one long. ignore are the fighters.
function FinisherCamera.play(from: Vector3, forward: Vector3, ignore: { Instance })
	local mode = CameraController.getMode()
	if mode ~= MODE then
		previous = mode
	end
	local current: Scene = { from = from, forward = forward, side = 1, startedAt = os.clock() }
	if isHidden(current, 1, ignore) and not isHidden(current, -1, ignore) then
		current.side = -1
	end
	scene = current
	CameraController.setMode(MODE)
end

-- Gives the camera back, unless something else has taken it meanwhile
function FinisherCamera.stop()
	if CameraController.getMode() == MODE and previous then
		CameraController.setMode(previous)
	end
	scene = nil
end

function FinisherCamera.start()
	CameraController.register(MODE, {
		update = function()
			local current = scene
			if not current then
				return nil
			end
			return view(current, current.side, (os.clock() - current.startedAt) / Config.duration)
		end,
	})
end

return FinisherCamera
