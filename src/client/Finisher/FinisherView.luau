--!strict
-- Shows every finisher as the server starts it: effects and sound for everybody, and for the attacker's own client the
-- position, the clip and the impact frames. The camera stays as the player has it. The enemy's clip is played by the server.

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Finisher)
local AttackConfig = require(ReplicatedStorage.Shared.Config.Attack)
local VfxConfig = require(ReplicatedStorage.Shared.Config.AttackVfx)
local EnemyConfig = require(ReplicatedStorage.Shared.Config.Enemy)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local ScreenPunch = require(script.Parent.Parent.Camera.ScreenPunch)
local CombatFacing = require(script.Parent.Parent.Movement.CombatFacing)
local AttackInput = require(script.Parent.Parent.Attack.AttackInput)
local CombatActions = require(script.Parent.Parent.Combat.CombatActions)
local DodgeInput = require(script.Parent.Parent.Dodge.DodgeInput)
local KnockbackView = require(script.Parent.Parent.Combat.KnockbackView)
local AttackSound = require(script.Parent.Parent.Vfx.AttackSound)
local HitView = require(script.Parent.Parent.Vfx.HitView)
local SlashView = require(script.Parent.Parent.Vfx.SlashView)
local ImpactFrames = require(script.Parent.ImpactFrames)
local ImpactShape = require(script.Parent.ImpactShape)
local FinisherWalk = require(script.Parent.FinisherWalk)

local FinisherView = {}

-- The combo's fourth attack, which stands in for the clip and lends the sound and the size of the hit
local FINISHER_ATTACK = #AttackConfig.combo.hits
-- The finisher is a stab, so its slash and the way the hit flies are not that attack's
local SLASH = "thrust"

local function playClip(humanoid: Humanoid): AnimationTrack?
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local placeholder = Config.clips.player == ""
	local attack = AttackConfig.combo.hits[FINISHER_ATTACK]
	local animation = Instance.new("Animation")
	animation.AnimationId = if placeholder then attack.clip else Config.clips.player
	local track = animator:LoadAnimation(animation)
	track.Priority = (Enum.AnimationPriority :: any)[Config.clips.priority]
	track.Looped = false
	-- The placeholder starts late, so that its blade arrives when the real one would
	task.delay(if placeholder then Config.hitTime - attack.hitTime else 0, function()
		if humanoid.Health > 0 then
			track:Play(Config.clips.fadeInTime)
		end
	end)
	return track
end

-- Fetches the clips and sounds ahead, so that the first finisher does not start late
local function preload()
	local assets = {}
	for _, id in { Config.clips.player, Config.clips.enemy } do
		if id ~= "" then
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			table.insert(assets, animation)
		end
	end
	for _, id in { Config.sounds.hit, Config.sounds.pull } do
		if id ~= "" then
			local sound = Instance.new("Sound")
			sound.SoundId = id
			table.insert(assets, sound)
		end
	end
	ContentProvider:PreloadAsync(assets)
end

-- Holds the clips still while the frames show, then plays them a little fast until they have made up for it: the
-- server's times do not wait, and a jump ahead would show.
local function freeze(models: { Model })
	local held: { [AnimationTrack]: number } = {}
	for _, model in models do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if animator then
			for _, track in animator:GetPlayingAnimationTracks() do
				held[track] = track.Speed
				track:AdjustSpeed(0)
			end
		end
	end
	local time = ImpactShape.holdTime(Config.impact)
	task.delay(time, function()
		for track, speed in held do
			if track.Looped then
				track:AdjustSpeed(speed)
				continue
			end
			track:AdjustSpeed(speed * FinisherWalk.catchUp(time, Config.catchUp))
			task.delay(Config.catchUp, function()
				track:AdjustSpeed(speed)
			end)
		end
	end)
end

-- Glides the root from where it is to spot, turning it to face forward
local function walkIn(humanoid: Humanoid, root: BasePart, spot: Vector3, forward: Vector3)
	local origin = root.Position
	local facing = CFrame.lookAlong(Vector3.zero, root.CFrame.LookVector * Vector3.new(1, 0, 1))
	local toward = CFrame.lookAlong(Vector3.zero, forward)
	local startedAt = os.clock()
	local connection: RBXScriptConnection
	local function move()
		local time = os.clock() - startedAt
		local at = origin:Lerp(spot, FinisherWalk.progress(time, Config.walk.time))
		root.CFrame = CFrame.new(at) * facing:Lerp(toward, FinisherWalk.progress(time, Config.walk.settle))
		root.AssemblyLinearVelocity = Vector3.zero
		if time >= Config.walk.time or humanoid.Health <= 0 then
			connection:Disconnect()
		end
	end
	connection = RunService.PreSimulation:Connect(move)
	move()
end

-- Walks the local character up to the enemy, locked until the finisher is over
local function playOwn(enemy: Model, enemyRoot: BasePart, character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	CombatActions.forget()
	KnockbackView.stop() -- or it would fight the walk in
	DodgeInput.stop()
	AttackInput.stagger()
	CombatActions.startStagger(Config.duration)

	local offset = root.Position - enemyRoot.Position
	local x, z = AimMath.horizontal(offset.X, offset.Z)
	local look = enemyRoot.CFrame.LookVector
	local away = if x and z then Vector3.new(x, 0, z) else Vector3.new(look.X, 0, look.Z).Unit
	local spot = Vector3.new(enemyRoot.Position.X, root.Position.Y, enemyRoot.Position.Z) + away * Config.distance
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character, enemy }
	params.RespectCanCollide = true
	spot -= (-away):Cross(Vector3.yAxis) * Config.aside -- their left
	local function isBlocked(to: Vector3): boolean
		return Workspace:Raycast(enemyRoot.Position, to - enemyRoot.Position, params) ~= nil
	end
	-- Not through a wall: it stays put instead
	if isBlocked(spot) then
		spot = root.Position
	end
	-- The camera keeps aiming where the player looks, so it must not turn them away from the enemy meanwhile
	CombatFacing.suspend(Config.duration)
	walkIn(humanoid, root, spot, -away)

	local track = playClip(humanoid)

	task.delay(Config.hitTime, function()
		if humanoid.Health > 0 then
			ImpactFrames.play({ character, enemy })
			freeze({ character, enemy })
			ScreenPunch.play("finisher")
		end
	end)
	task.delay(Config.pullTime, function()
		if humanoid.Health > 0 then
			ScreenPunch.play("finisherPull")
		end
	end)
	-- Before its end, so that it blends out and does not just drop
	task.delay(Config.duration - Config.clips.fadeOutTime, function()
		if track then
			track:Stop(Config.clips.fadeOutTime)
		end
	end)
end

local function play(enemy: Model)
	local by = enemy:GetAttribute(Config.byAttribute)
	local startedAt = enemy:GetAttribute(Config.startedAttribute)
	if type(by) ~= "number" or type(startedAt) ~= "number" then
		return
	end
	-- One that is already over, seen as the enemy streams in
	if Workspace:GetServerTimeNow() - startedAt > Config.hitTime then
		return
	end
	local attacker = Players:GetPlayerByUserId(by)
	local character = attacker and attacker.Character
	local enemyRoot = enemy:FindFirstChild("HumanoidRootPart")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not enemyRoot or not enemyRoot:IsA("BasePart") or not root or not root:IsA("BasePart") then
		return
	end
	if attacker == Players.LocalPlayer then
		playOwn(enemy, enemyRoot, character)
	end

	task.delay(Config.hitTime, function()
		if not enemyRoot.Parent or not root.Parent then
			return
		end
		-- The placeholder clip brings its own slash
		if Config.clips.player ~= "" then
			SlashView.play(root, FINISHER_ATTACK, SLASH)
		end
		HitView.play(enemyRoot, root, FINISHER_ATTACK, VfxConfig.slash.named[SLASH].push)
		if not AttackSound.finisher(enemyRoot, "hit") then
			AttackSound.hit(enemyRoot, FINISHER_ATTACK)
		end
	end)
	task.delay(Config.pullTime, function()
		if enemyRoot.Parent and root.Parent then
			HitView.play(enemyRoot, root, 1)
			AttackSound.finisher(enemyRoot, "pull")
		end
	end)
end

local function watch(model: Instance)
	if model:IsA("Model") then
		model:GetAttributeChangedSignal(Config.startedAttribute):Connect(function()
			play(model)
		end)
	end
end

function FinisherView.start()
	task.spawn(preload)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		ImpactFrames.stop()
		CombatFacing.suspend(0)
	end)
	CollectionService:GetInstanceAddedSignal(EnemyConfig.tag):Connect(watch)
	for _, model in CollectionService:GetTagged(EnemyConfig.tag) do
		watch(model)
	end
end

return FinisherView
