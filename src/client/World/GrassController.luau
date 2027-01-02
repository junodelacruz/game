--!strict
-- Sways the tagged grass clumps near the camera. Only this client sees the movement; the server's grass is still.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Grass)
local GrassSway = require(ReplicatedStorage.Shared.World.GrassSway)

-- Each clump's CFrame as placed, which every frame's lean starts from
local clumps: { [BasePart]: CFrame } = {}

local GrassController = {}

local function add(instance: Instance)
	if instance:IsA("BasePart") then
		clumps[instance] = instance.CFrame
	end
end

local function remove(instance: Instance)
	clumps[instance :: BasePart] = nil
end

local function update()
	local camera = workspace.CurrentCamera
	if not camera or GuiService.ReducedMotionEnabled then
		return
	end

	local focus = camera.Focus.Position
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local playerX = if root then root.Position.X else nil
	local playerZ = if root then root.Position.Z else nil
	local time = os.clock()

	local parts: { BasePart } = {}
	local frames: { CFrame } = {}
	for part, placed in clumps do
		local position = placed.Position
		if (position - focus).Magnitude > Config.radius then
			continue
		end

		local tiltX, tiltZ = GrassSway.tilt(Config, position.X, position.Z, time, playerX, playerZ)
		local angle = math.sqrt(tiltX * tiltX + tiltZ * tiltZ)
		local half = Vector3.new(0, part.Size.Y / 2, 0)
		local base = placed:PointToWorldSpace(-half)
		local lean = if angle > 0.001
			then CFrame.fromAxisAngle(Vector3.new(tiltZ, 0, -tiltX).Unit, angle)
			else CFrame.identity

		table.insert(parts, part)
		table.insert(frames, CFrame.new(base) * lean * placed.Rotation * CFrame.new(half))
	end

	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function GrassController.start()
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(remove)
	for _, instance in CollectionService:GetTagged(Config.tag) do
		add(instance)
	end
	RunService.PreRender:Connect(update)
end

return GrassController
