--!strict
-- Starts the attack effects of every player's character on this client. Roblox replicates the attack animations, and
-- their markers say when to start. A hit shows when a dummy's health drops. The server sends nothing extra.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AttackConfig = require(ReplicatedStorage.Shared.Config.Attack)
local Config = require(ReplicatedStorage.Shared.Config.AttackVfx)
local DustConfig = require(ReplicatedStorage.Shared.Config.Dust)
local DummyConfig = require(ReplicatedStorage.Shared.Config.TrainingDummy)
local CameraShake = require(script.Parent.Parent.Camera.CameraShake)
local AttackAnimation = require(script.Parent.Parent.Attack.AttackAnimation)
local AttackSound = require(script.Parent.AttackSound)
local DustVfx = require(script.Parent.DustVfx)
local GlintView = require(script.Parent.GlintView)
local HitShape = require(script.Parent.HitShape)
local HitView = require(script.Parent.HitView)
local SlashView = require(script.Parent.SlashView)

local AttackVfx = {}

local attackOf: { [string]: number } = {} -- the combo step of each clip
for attack, hit in AttackConfig.combo.hits do
	attackOf[hit.clip] = attack
end

-- The latest swing of each character. A hit is matched to one of them, because the server does not say who made it.
type Swing = { attack: number, at: number, frozen: boolean }
local latest: { [BasePart]: Swing } = setmetatable({}, { __mode = "k" }) :: any

local function isNear(position: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude <= Config.maxDistance
end

local function onHit(target: BasePart)
	local roots: { BasePart } = {}
	local swings: { HitShape.Swing } = {}
	for root, swing in latest do
		if root:IsDescendantOf(Workspace) then
			table.insert(roots, root)
			table.insert(swings, { at = swing.at, distance = (root.Position - target.Position).Magnitude })
		end
	end
	local index = HitShape.findSwing(swings, os.clock(), Config.hit.maxDelay, Config.hit.maxReach)
	if not index then
		return -- the damage did not come from a swing seen here
	end
	local root = roots[index]
	local swing = latest[root]

	local character = Players.LocalPlayer.Character
	if character and root:IsDescendantOf(character) and not swing.frozen then
		swing.frozen = true -- once, however many targets it hits
		AttackAnimation.freeze(Config.hit.freeze.time, Config.hit.freeze.catchUp)
		CameraShake.play(swing.attack)
	end
	AttackSound.hit(target, swing.attack)
	if isNear(target.Position) then
		HitView.play(target, root, swing.attack)
	end
end

local function watchDummy(model: Instance)
	local root = model:WaitForChild("HumanoidRootPart", math.huge) :: BasePart
	local last = model:GetAttribute(DummyConfig.healthAttribute)
	model:GetAttributeChangedSignal(DummyConfig.healthAttribute):Connect(function()
		local health = model:GetAttribute(DummyConfig.healthAttribute)
		if type(health) == "number" and type(last) == "number" and health < last then
			onHit(root)
		end
		last = health
	end)
end

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", math.huge) :: Humanoid
	local animator = humanoid:WaitForChild("Animator", math.huge) :: Animator
	local root = character:WaitForChild("HumanoidRootPart", math.huge) :: BasePart

	-- The same track plays again at every attack, and its markers need connecting once
	local known: { [AnimationTrack]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	animator.AnimationPlayed:Connect(function(track)
		local animation = track.Animation
		local attack = animation and attackOf[animation.AnimationId]
		if not attack then
			return
		end
		local sword = character:FindFirstChild(Config.glint.sword)
		if sword and sword:IsA("BasePart") and isNear(root.Position) then
			GlintView.play(sword, attack)
		end
		if known[track] then
			return
		end
		known[track] = true
		track:GetMarkerReachedSignal(DustConfig.plantMarker):Connect(function()
			DustVfx.plant(root, attack)
		end)
		track:GetMarkerReachedSignal(Config.startMarker):Connect(function()
			latest[root] = { attack = attack, at = os.clock(), frozen = false }
			AttackSound.swing(root, attack)
			if isNear(root.Position) then
				SlashView.play(root, attack)
			end
		end)
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

function AttackVfx.start()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(watchPlayer, player)
	end
	CollectionService:GetInstanceAddedSignal(DummyConfig.tag):Connect(watchDummy)
	for _, model in CollectionService:GetTagged(DummyConfig.tag) do
		task.spawn(watchDummy, model)
	end
end

return AttackVfx
