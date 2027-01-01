--!strict
-- Starts the attack effects of every player's character, and the slashes of enemies, on this client. Roblox replicates
-- players' attack animations, EnemySwingView plays enemies', and their markers say when to start. A hit shows when a
-- target's health drops. The server sends nothing extra for either.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AttackConfig = require(ReplicatedStorage.Shared.Config.Attack)
local Config = require(ReplicatedStorage.Shared.Config.AttackVfx)
local DustConfig = require(ReplicatedStorage.Shared.Config.Dust)
local EnemyConfig = require(ReplicatedStorage.Shared.Config.Enemy)
local CameraShake = require(script.Parent.Parent.Camera.CameraShake)
local AttackAnimation = require(script.Parent.Parent.Attack.AttackAnimation)
local TargetWatch = require(script.Parent.Parent.Attack.TargetWatch)
local AttackSound = require(script.Parent.AttackSound)
local DustVfx = require(script.Parent.DustVfx)
local GlintView = require(script.Parent.GlintView)
local EnemyRegistry = require(ReplicatedStorage.Shared.Enemy.EnemyRegistry)
local HitShape = require(script.Parent.HitShape)
local HitView = require(script.Parent.HitView)
local SlashView = require(script.Parent.SlashView)

local AttackVfx = {}

local attackOf: { [string]: number } = {} -- the combo step of each clip, enemies' own clips included
for attack, hit in AttackConfig.combo.hits do
	attackOf[hit.clip] = attack
end
-- The charged slash and the dash swing hit twice, each hit with a marker and effects of its own
type Blow = { marker: string, effect: number, slash: string? }
local blows: { [string]: { [string]: Blow } } = {} -- by clip, then marker
local markerNames: { [string]: boolean } = { [Config.startMarker] = true }
for _, attack in { AttackConfig.charge.release, AttackConfig.dash } :: { { clip: string, hits: { Blow } } } do
	attackOf[attack.clip] = attack.hits[1].effect
	local byMarker: { [string]: Blow } = {}
	for _, blow in attack.hits do
		byMarker[blow.marker] = blow
		markerNames[blow.marker] = true
	end
	blows[attack.clip] = byMarker
end
local slashOf: { [string]: string } = {} -- enemy clips whose slash has a shape of its own
for _, definition in EnemyRegistry.definitions do
	for _, attack in definition.attacks do
		attackOf[attack.clip] = attack.effect
		if attack.slash then
			slashOf[attack.clip] = attack.slash
		end
	end
end

-- The latest swing of each player's character. A hit is matched to one of them, because the server does not say who made
-- it. Enemies are left out: they cannot damage targets, and one swinging nearby would take over a player's hit.
type Swing = { attack: number, at: number, frozen: boolean, shape: string? }
local latest: { [BasePart]: Swing } = setmetatable({}, { __mode = "k" }) :: any

-- The latest swing of each enemy, to match with a player's loss of health
local enemySwings: { [BasePart]: { attack: number, at: number, shape: string? } } = setmetatable({}, { __mode = "k" }) :: any

local function isNear(position: Vector3): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude <= Config.maxDistance
end

-- The root of the swinger, among from, whose swing damaged the target; nil if none seen here did
local function findAttacker(target: BasePart, from: { [BasePart]: any }, reach: number): BasePart?
	local roots: { BasePart } = {}
	local swings: { HitShape.Swing } = {}
	for root, swing in from do
		if root:IsDescendantOf(Workspace) then
			table.insert(roots, root)
			table.insert(swings, { at = swing.at, distance = (root.Position - target.Position).Magnitude })
		end
	end
	local index = HitShape.findSwing(swings, os.clock(), Config.hit.maxDelay, reach)
	return if index then roots[index] else nil
end

-- An enemy hit a player: the flash and that attack's hit sound, no freeze or shake. A blocked or parried blow takes no
-- health, so it does not come here; GuardVfx has its sounds.
local function onPlayerHit(target: BasePart)
	local root = findAttacker(target, enemySwings, Config.hit.enemyMaxReach)
	if not root then
		return
	end
	local swing = enemySwings[root]
	AttackSound.hit(target, swing.attack)
	if isNear(target.Position) then
		local shape = if swing.shape then (Config.slash.named :: any)[swing.shape] else nil
		HitView.play(target, root, swing.attack, shape and shape.push)
	end
end

local function onHit(target: BasePart)
	local root = findAttacker(target, latest, Config.hit.maxReach)
	if not root then
		return -- the damage did not come from a swing seen here
	end
	local swing = latest[root]

	local character = Players.LocalPlayer.Character
	if character and root:IsDescendantOf(character) and not swing.frozen then
		swing.frozen = true -- once, however many targets it hits
		AttackAnimation.freeze(Config.hit.attacks[swing.attack].freeze, Config.hit.freezeCatchUp)
		CameraShake.play(swing.attack)
	end
	AttackSound.hit(target, swing.attack)
	if isNear(target.Position) then
		local shape = if swing.shape then (Config.slash.named :: any)[swing.shape] else nil
		HitView.play(target, root, swing.attack, shape and shape.push)
	end
end

type OnAttack = (attack: number, clip: string) -> ()

-- Calls started when the animator begins an attack of the combo, and the function of each marker when the clip gets
-- there. Returns the function that stops it.
local function watchAttacks(animator: Animator, started: OnAttack?, markers: { [string]: OnAttack }): () -> ()
	local connections: { RBXScriptConnection } = {}
	-- The same track plays again at every attack, and its markers need connecting once
	local known: { [AnimationTrack]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local played = animator.AnimationPlayed:Connect(function(track)
		local animation = track.Animation
		local clip = if animation then animation.AnimationId else ""
		local attack = attackOf[clip]
		if not attack then
			return
		end
		if started then
			started(attack, clip)
		end
		if known[track] then
			return
		end
		known[track] = true
		for marker, reached in markers do
			local connection = track:GetMarkerReachedSignal(marker):Connect(function()
				reached(attack, clip)
			end)
			table.insert(connections, connection)
		end
	end)
	table.insert(connections, played)

	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
	end
end

-- Returns the function that cuts it short
local function slash(root: BasePart, attack: number, shape: string?): () -> ()
	local stopSound = AttackSound.swing(root, attack)
	local stopSlash = if isNear(root.Position) then SlashView.play(root, attack, shape) else nil
	return function()
		stopSound()
		if stopSlash then
			stopSlash()
		end
	end
end

local function watchCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", math.huge) :: Humanoid
	local animator = humanoid:WaitForChild("Animator", math.huge) :: Animator
	local root = character:WaitForChild("HumanoidRootPart", math.huge) :: BasePart

	local health = humanoid.Health
	humanoid.HealthChanged:Connect(function(new: number)
		if new < health then
			onPlayerHit(root)
		end
		health = new
	end)

	local reached: { [string]: OnAttack } = {
		[DustConfig.plantMarker] = function(attack)
			DustVfx.plant(root, attack)
		end,
	}
	for marker in markerNames do
		reached[marker] = function(attack, clip)
			local byMarker = blows[clip]
			local blow = byMarker and byMarker[marker]
			-- A clip with blows of its own takes each one's effects; any other has one slash, at the start marker
			if byMarker and not blow or not byMarker and marker ~= Config.startMarker then
				return
			end
			local effect = if blow then blow.effect else attack
			local shape = if blow then blow.slash else nil
			latest[root] = { attack = effect, at = os.clock(), frozen = false, shape = shape }
			slash(root, effect, shape)
		end
	end

	watchAttacks(animator, function(attack)
		local sword = character:FindFirstChild(Config.glint.sword)
		if sword and sword:IsA("BasePart") and isNear(root.Position) then
			GlintView.play(sword, attack)
		end
	end, reached)
end

-- The slash and swing sound of an enemy. Returns the function that ends them, also in the middle of a swing.
local function watchEnemy(model: Instance, root: BasePart): () -> ()
	local stopWatching: (() -> ())? = nil
	local stopSlash: (() -> ())? = nil
	-- In a thread of its own, because these can arrive after the root part
	local waiting = task.spawn(function()
		local humanoid = model:WaitForChild("Humanoid", math.huge) :: Humanoid
		local animator = humanoid:WaitForChild("Animator", math.huge) :: Animator
		stopWatching = watchAttacks(animator, nil, {
			[Config.startMarker] = function(attack, clip)
				enemySwings[root] = { attack = attack, at = os.clock(), shape = slashOf[clip] }
				stopSlash = slash(root, attack, slashOf[clip])
			end,
		})
	end)

	return function()
		if stopWatching then
			stopWatching()
		else
			task.cancel(waiting)
		end
		enemySwings[root] = nil
		if stopSlash then
			stopSlash()
		end
	end
end

-- An enemy is a target from its first moment until its defeat, so this also says when its swings must end
local function watchTarget(model: Instance, root: BasePart): TargetWatch.Watcher
	return {
		healthChanged = function(damage)
			if damage > 0 then
				onHit(root)
			end
		end,
		gone = if CollectionService:HasTag(model, EnemyConfig.tag) then watchEnemy(model, root) else nil,
	}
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
	TargetWatch.observe(watchTarget)
end

return AttackVfx
