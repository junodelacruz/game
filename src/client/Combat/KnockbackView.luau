--!strict
-- Carries out the push the server decided on the local character, up to a wall. See docs/systems/knockback.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Knockback)
local Knockback = require(ReplicatedStorage.Shared.Combat.Knockback)

local KnockbackView = {}

local current: Knockback.Push? = nil

local function move(character: Model, root: BasePart, offset: Vector3)
	local distance = offset.Magnitude
	if distance < 1e-4 then
		return
	end
	local direction = offset.Unit
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local reach = direction * (distance + Config.wallClearance)
	local block = Workspace:Blockcast(root.CFrame, root.Size, reach, params)
	-- The block misses a wall that it starts in, such as one the character leans against. The ray does not.
	local half = root.Size.Z / 2
	local ray = Workspace:Raycast(root.Position, direction * (half + distance + Config.wallClearance), params)
	local fits = Knockback.fit(
		distance,
		Config.wallClearance,
		if block then block.Distance else nil,
		if ray then ray.Distance - half else nil
	)
	root.CFrame += direction * fits
end

function KnockbackView.stop()
	current = nil
end

local function onPush()
	local offset = Players.LocalPlayer:GetAttribute(Config.offsetAttribute)
	if typeof(offset) ~= "Vector3" or offset.Magnitude < 1e-3 then
		return
	end
	local direction = offset.Unit
	current = Knockback.start(current, direction.X, direction.Z, offset.Magnitude, os.clock(), Config.duration)
end

function KnockbackView.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(KnockbackView.stop)
	player:GetAttributeChangedSignal(Config.timeAttribute):Connect(onPush)
	RunService.Heartbeat:Connect(function()
		local push = current
		if not push then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		if not character or not humanoid or humanoid.Health <= 0 or not root then
			current = nil
			return
		end
		local left, x, z = Knockback.advance(push, os.clock())
		current = left
		move(character, root, Vector3.new(x, 0, z))
	end)
end

return KnockbackView
