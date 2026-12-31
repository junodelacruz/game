--!strict
-- Kicks up dust under every player's feet on this client: at each running step, and where an attack plants a foot.
-- Steps are read from how the feet move, so every run animation works without markers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Dust)
local DodgeConfig = require(ReplicatedStorage.Shared.Config.Dodge)
local Mist = require(script.Parent.Mist)
local StepLogic = require(script.Parent.StepLogic)

local DustVfx = {}

local FEET = { "LeftFoot", "RightFoot" }

local lifted: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function isNear(position: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude <= Config.maxDistance
end

-- The ground under a foot, and its color
local function findGround(character: Model, foot: BasePart): (Vector3?, Color3)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	local above = 0.5 -- the foot can reach a little into the ground
	local origin = foot.Position + Vector3.yAxis * above
	local reach = above + foot.Size.Y / 2 + Config.groundReach
	local result = Workspace:Raycast(origin, -Vector3.yAxis * reach, params)
	if not result then
		return nil, Color3.new()
	end
	if result.Instance == Workspace.Terrain then
		return result.Position, Workspace.Terrain:GetMaterialColor(result.Material)
	end
	return result.Position, (result.Instance :: BasePart).Color
end

-- The height of a foot's lowest corner
local function lowest(foot: BasePart): number
	local frame, size = foot.CFrame, foot.Size
	local half = math.abs(frame.XVector.Y) * size.X
		+ math.abs(frame.YVector.Y) * size.Y
		+ math.abs(frame.ZVector.Y) * size.Z
	return frame.Position.Y - half / 2
end

local function checkSteps(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or not isNear(root.Position) then
		return
	end
	local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local speed = velocity.Magnitude
	local floor = root.Position.Y - root.Size.Y / 2 - humanoid.HipHeight
	for _, name in FEET do
		local foot = character:FindFirstChild(name)
		if not foot or not foot:IsA("BasePart") then
			continue
		end
		local up, landed = StepLogic.update(lifted[foot] == true, lowest(foot) - floor, speed, Config.step)
		lifted[foot] = up
		if landed then
			local ground, color = findGround(character, foot)
			if ground then
				local back = -velocity.Unit + Vector3.yAxis * Config.step.upward
				Mist.burst(ground, back, Config.kick, Config.step.scale, color)
			end
		end
	end
end

-- A burst where a foot is planted, thrown forward
local function burstAt(root: BasePart, plant: { foot: string, scale: number })
	local character = root.Parent
	local foot = character and character:FindFirstChild(plant.foot)
	if not foot or not foot:IsA("BasePart") or not isNear(root.Position) then
		return
	end
	local ground, color = findGround(character :: Model, foot)
	if ground then
		Mist.burst(ground + Vector3.yAxis * 0.15, root.CFrame.LookVector, Config.burst, plant.scale, color)
	end
end

-- Where an attack of the combo puts its foot down
function DustVfx.plant(root: BasePart, attack: number)
	local plant = Config.plants[attack]
	if plant then
		burstAt(root, plant)
	end
end

-- The roll's take-off and landing, for any player's character
local function watchRolls(character: Model)
	local humanoid = character:WaitForChild("Humanoid", math.huge) :: Humanoid
	local animator = humanoid:WaitForChild("Animator", math.huge) :: Animator
	local root = character:WaitForChild("HumanoidRootPart", math.huge) :: BasePart
	-- The same track plays again at every roll, and its markers need connecting once
	local known: { [AnimationTrack]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	animator.AnimationPlayed:Connect(function(track)
		local animation = track.Animation
		if not animation or animation.AnimationId ~= DodgeConfig.clip or known[track] then
			return
		end
		known[track] = true
		for marker, plant in Config.dodge do
			track:GetMarkerReachedSignal(marker):Connect(function()
				burstAt(root, plant)
			end)
		end
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchRolls)
	if player.Character then
		task.spawn(watchRolls, player.Character)
	end
end

function DustVfx.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	RunService.PreRender:Connect(function()
		for _, player in Players:GetPlayers() do
			if player.Character then
				checkSteps(player.Character)
			end
		end
	end)
end

return DustVfx
