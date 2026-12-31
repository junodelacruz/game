--!strict
-- Runs every enemy: tells EnemyState what is around it, and carries out what that decides with EnemyBody.
-- See docs/systems/enemy.md.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Enemy)
local DamageableConfig = require(ReplicatedStorage.Shared.Config.Damageable)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local AttackKinds = require(ReplicatedStorage.Shared.Enemy.AttackKinds)
local EnemyRegistry = require(ReplicatedStorage.Shared.Enemy.EnemyRegistry)
local EnemyTypes = require(ReplicatedStorage.Shared.Enemy.Types)
local ReactionConfig = require(ReplicatedStorage.Shared.Config.Reactions)
local ReactionRules = require(ReplicatedStorage.Shared.Combat.ReactionRules)
local DodgeConfig = require(ReplicatedStorage.Shared.Config.Dodge)
local GuardConfig = require(ReplicatedStorage.Shared.Config.Guard)
local DodgeService = require(script.Parent.Parent.Dodge.DodgeService)
local GuardService = require(script.Parent.Parent.Guard.GuardService)
local AttackService = require(script.Parent.Parent.Attack.AttackService)
local CombatModeService = require(script.Parent.Parent.CombatMode.CombatModeService)
local DamageTargets = require(script.Parent.Parent.Combat.DamageTargets)
local Detection = require(script.Parent.Detection)
local HitWait = require(script.Parent.Parent.Combat.HitWait)
local LineOfSight = require(script.Parent.Parent.Combat.LineOfSight)
local EnemyBody = require(script.Parent.EnemyBody)
local EnemyState = require(script.Parent.EnemyState)
local EnemySwing = require(script.Parent.EnemySwing)
local Route = require(script.Parent.Route)

local EnemyService = {}

type Enemy = {
	source: string, -- its reason for a player to be in combat
	definition: EnemyTypes.EnemyDefinition,
	template: Model, -- kept out of the world; every body is a copy
	home: CFrame,
	homeRoot: Vector3, -- where the root part is when it is home
	parent: Instance,
	state: EnemyState.State,
	swings: number, -- started by this body
	lunged: number, -- the share of the current swing's lunge already taken
	body: EnemyBody.Body?, -- none from shortly after a defeat until the respawn
	decidedAt: number?, -- when it last looked around
}

type LivingPlayer = { id: number, humanoid: Humanoid, root: BasePart }

-- A swing that reached a player, waiting to see if they dodged or guarded in time
type PendingHit = {
	at: number,
	player: Player,
	humanoid: Humanoid,
	damage: number,
	kind: AttackKinds.Kind?,
	enemy: Enemy,
	attacker: BasePart,
	-- From when it landed: where the player faced, and where the enemy was from them
	lookX: number,
	lookZ: number,
	toX: number,
	toZ: number,
}

local pendingHits: { PendingHit } = {}
local enemies: { [Enemy]: boolean } = {}
local bodies: { [Model]: Enemy } = {}
local created = 0
local generator = Random.new()

-- What enemies can hear, by UserId
local running: { [number]: boolean } = {}
local noisyAt: { [number]: number } = {} -- the last swing or roll
local sampled: { [number]: Vector3 } = {}

local function random(): number
	return generator:NextNumber()
end

local function findLivingPlayers(): { LivingPlayer }
	local living: { LivingPlayer } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") and root:IsDescendantOf(Workspace) then
			table.insert(living, { id = player.UserId, humanoid = humanoid, root = root })
		end
	end
	return living
end

-- From the positions the server sees, so a client cannot just claim to stand still
local function sampleRunning(deltaTime: number)
	local positions: { [number]: Vector3 } = {}
	for _, player in findLivingPlayers() do
		local position = player.root.Position
		local last = sampled[player.id]
		running[player.id] = last ~= nil
			and Detection.isRunning(position.X - last.X, position.Z - last.Z, deltaTime, Config.detection)
		positions[player.id] = position
	end
	sampled = positions
end

local function makeNoise(player: Player)
	noisyAt[player.UserId] = os.clock()
end

local function findPlayer(id: number?, living: { LivingPlayer }): LivingPlayer?
	for _, player in living do
		if player.id == id then
			return player
		end
	end
	return nil
end

local function look(enemy: Enemy, root: BasePart, living: { LivingPlayer }, now: number): EnemyState.View
	local position = root.Position
	local home = enemy.homeRoot - position
	local facing = root.CFrame.LookVector
	local facingX, facingZ = AimMath.horizontal(facing.X, facing.Z)

	local players = {}
	for _, player in living do
		local offset = player.root.Position - position
		local noise = noisyAt[player.id]
		local instance = Players:GetPlayerByUserId(player.id)
		table.insert(players, {
			id = player.id,
			dx = offset.X,
			dy = offset.Y,
			dz = offset.Z,
			running = running[player.id],
			fighting = noise ~= nil and now - noise <= Config.detection.hearing.noiseTime,
			rolledAgo = if instance then DodgeService.sinceRoll(instance, now) else nil,
		})
	end

	-- The limit keeps a slow frame from filling the meter at once
	local deltaTime = math.min(now - (enemy.decidedAt or now), Config.updateInterval * 3)
	enemy.decidedAt = now

	local seen: { [number]: boolean } = {} -- several rules can ask about the same player, and rays are not free
	return {
		random = random,
		now = now,
		x = position.X,
		y = position.Y,
		z = position.Z,
		deltaTime = deltaTime,
		homeDistance = Route.distance(home.X, home.Y, home.Z, Config.path.waypointHeight),
		facingX = facingX or 0,
		facingZ = facingZ or -1,
		players = players,
		hasLineOfSight = function(id: number): boolean
			if seen[id] == nil then
				local player = findPlayer(id, living)
				seen[id] = player ~= nil and LineOfSight.isClear(position, player.root.Position)
			end
			return seen[id]
		end,
	}
end

local function setCombat(enemy: Enemy, id: number?, active: boolean)
	local player = id and Players:GetPlayerByUserId(id)
	if player then
		CombatModeService.setSource(player, enemy.source, active)
	end
end

local function showAwareness(body: EnemyBody.Body, state: EnemyState.State)
	if Config.detection.instant then
		return
	end
	-- Rounded, so that it is not sent for changes too small to see
	local meter = math.floor((state.meter or 0) * 50 + 0.5) / 50
	body.model:SetAttribute(Config.detectionAttribute, meter)
	body.model:SetAttribute(Config.awarenessAttribute, Detection.awareness(state.mode, state.target ~= nil))
end

-- Makes a new state the current one and shows what changed. The one place that does.
local function apply(enemy: Enemy, state: EnemyState.State)
	local previous = enemy.state
	if state == previous then
		return
	end
	enemy.state = state
	local lost, gained = EnemyState.targetChange(previous, state)
	setCombat(enemy, lost, false)
	setCombat(enemy, gained, true)

	local body = enemy.body
	if not body then
		return
	end
	showAwareness(body, state)
	if state.health ~= previous.health then
		body.model:SetAttribute(DamageableConfig.healthAttribute, state.health)
	end
	if state.mode == "defeated" then
		DamageTargets.unregister(body.model)
		EnemyBody.endSwing(body)
		EnemyBody.fallApart(body)
		return
	end

	local swing, before = state.swing, previous.swing
	-- A follow-up in a combo replaces the swing before it
	if swing and (not before or swing.startedAt ~= before.startedAt) then
		enemy.swings += 1
		enemy.lunged = 0
		body.model:SetAttribute(Config.swingAttribute, enemy.swings)
		-- The state counts in os.clock time; clients share only the server's clock
		local startedAt = Workspace:GetServerTimeNow() - (os.clock() - swing.startedAt)
		local attack = EnemySwing.attackOf(swing, enemy.definition.attacks, enemy.definition.swing)
		EnemyBody.startSwing(body, swing.attack, attack.windUp, swing.hold, startedAt)
	elseif before and not swing then
		EnemyBody.endSwing(body)
	end
end

-- Carries the current swing on: the run-up, then the lunge. Returns how far it lunged.
local function swingOn(
	enemy: Enemy,
	body: EnemyBody.Body,
	swing: EnemySwing.Swing,
	target: LivingPlayer?,
	now: number
): number
	local definition = enemy.definition
	local attack = EnemySwing.attackOf(swing, definition.attacks, definition.swing)
	local offset = if target then target.root.Position - body.root.Position else nil
	local runUp = EnemySwing.advances(swing, now, attack, definition.swing)
	local flat = if offset then Vector2.new(offset.X, offset.Z).Magnitude else 0
	if runUp and target and flat > definition.swing.stopDistance then
		EnemyBody.advance(body, target.root.Position, swing.aimX, swing.aimZ, now)
	else
		EnemyBody.standFacing(body, swing.aimX, swing.aimZ)
	end

	local share = EnemySwing.lungeShare(swing, now, attack, definition.swing)
	local step = attack.lunge * (share - enemy.lunged)
	if swing.chasing and offset then
		-- A caught roll: dash after them, as far as it takes, rather than the attack's own lunge
		step = EnemySwing.chaseStep(enemy.lunged, share, flat, definition.swing)
	elseif offset then
		step = EnemySwing.lungeStep(swing, step, offset.X, offset.Z, definition.swing)
	end
	enemy.lunged = share
	EnemyBody.slide(body, Vector3.new(swing.aimX, 0, swing.aimZ) * step)
	return step
end

local function hideBody(enemy: Enemy)
	local body = enemy.body
	if body then
		enemy.body = nil
		bodies[body.model] = nil -- first, so its removal is not taken for a loss
		EnemyBody.destroy(body)
	end
end

-- Shows how a hit from attackerRoot, which took the health from before, landed on the body
local function react(enemy: Enemy, before: EnemyState.State, amount: number, attackerRoot: BasePart)
	local body, state = enemy.body, enemy.state
	if not body or state.mode == "defeated" or state.health == before.health then
		return
	end
	local facing, offset = body.root.CFrame.LookVector, attackerRoot.Position - body.root.Position
	local lookX, lookZ = AimMath.horizontal(facing.X, facing.Z)
	local direction =
		ReactionRules.direction(lookX or 0, lookZ or -1, offset.X, offset.Z, ReactionConfig.frontHalfAngle)
	local reaction = ReactionRules.enemy(
		amount,
		ReactionConfig.enemy.heavyDamage,
		state.mode == "flinch" and before.mode ~= "flinch",
		state.mode == "swing",
		direction
	)
	if reaction then
		EnemyBody.react(body, reaction)
	end
end

-- Tells the player's own client which hit reaction to play
local function showHit(hit: PendingHit)
	local direction = ReactionRules.direction(hit.lookX, hit.lookZ, hit.toX, hit.toZ, ReactionConfig.frontHalfAngle)
	local config = ReactionConfig.player
	hit.player:SetAttribute(config.clipAttribute, ReactionRules.pick(hit.damage, config.heavyDamage, direction))
	hit.player:SetAttribute(config.timeAttribute, Workspace:GetServerTimeNow())
end

local function spawnBody(enemy: Enemy)
	hideBody(enemy)
	local body = EnemyBody.create(enemy.template, enemy.home, enemy.parent, enemy.definition)
	local model = body.model
	enemy.body = body
	enemy.swings = 0
	enemy.lunged = 0
	bodies[model] = enemy
	body.humanoid.Died:Connect(function()
		-- Its own defeat has already changed the state; this is for a death that came from elsewhere
		if enemy.body == body then
			apply(enemy, EnemyState.defeat(enemy.state, os.clock()))
		end
	end)

	model:SetAttribute(DamageableConfig.maxHealthAttribute, enemy.definition.maxHealth)
	model:SetAttribute(DamageableConfig.healthAttribute, enemy.state.health)
	CollectionService:AddTag(model, Config.tag)
	showAwareness(body, enemy.state)
	DamageTargets.register(model, function(amount, attacker)
		local before = enemy.state
		local state = EnemyState.damage(enemy.state, amount, os.clock(), enemy.definition)
		local character = attacker.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		-- A hit tells it who is there, unless the hit did nothing
		if state ~= enemy.state and root and root:IsA("BasePart") then
			local at = root.Position
			state = EnemyState.alert(state, attacker.UserId, { x = at.X, y = at.Y, z = at.Z }, Config.detection)
		end
		apply(enemy, state)
		if root and root:IsA("BasePart") then
			react(enemy, before, amount, root)
		end
	end)
end

-- Ends an enemy for good. Its body, if it still has one, is left standing.
local function remove(enemy: Enemy)
	enemies[enemy] = nil
	setCombat(enemy, enemy.state.target, false)
	local body = enemy.body
	if body then
		enemy.body = nil
		bodies[body.model] = nil
		DamageTargets.unregister(body.model)
		local facing = body.root.CFrame.LookVector
		EnemyBody.endSwing(body)
		EnemyBody.standFacing(body, facing.X, facing.Z)
	end
	enemy.template:Destroy()
end

local function updateDefeated(enemy: Enemy, now: number)
	if not EnemyState.isVisible(enemy.state, now, Config.defeatedVisibleTime) then
		hideBody(enemy)
	end
	local state = EnemyState.respawn(enemy.state, now, enemy.definition)
	if state == enemy.state then
		return
	elseif not enemy.parent:IsDescendantOf(Workspace) and enemy.parent ~= Workspace then
		remove(enemy) -- the place it lived in is gone
		return
	end
	apply(enemy, state)
	spawnBody(enemy)
end

local function act(
	enemy: Enemy,
	body: EnemyBody.Body,
	view: EnemyState.View,
	living: { LivingPlayer },
	deltaTime: number
)
	local lungeSpeed: number? = nil
	local state = enemy.state
	local action = EnemyState.action(state, view, enemy.definition)
	local target = findPlayer(state.target, living)
	local point = state.lastSeen
	local lastSeen = if point then Vector3.new(point.x, point.y, point.z) else nil
	if action == "chase" and target then
		-- With a detection meter it only knows where it last saw or heard them
		EnemyBody.walkTo(body, lastSeen or target.root.Position, view.now)
	elseif action == "home" then
		EnemyBody.walkTo(body, enemy.homeRoot, view.now)
	elseif action == "swing" and state.swing then
		lungeSpeed = swingOn(enemy, body, state.swing, target, view.now) / deltaTime
	elseif action == "face" and target then
		local offset = target.root.Position - body.root.Position
		local x, z = AimMath.horizontal(offset.X, offset.Z)
		EnemyBody.standFacing(body, x or view.facingX, z or view.facingZ)
	elseif action == "goSee" and lastSeen then
		EnemyBody.walkTo(body, lastSeen, view.now)
	elseif action == "watch" and lastSeen then
		local offset = lastSeen - body.root.Position
		local x, z = AimMath.horizontal(offset.X, offset.Z)
		EnemyBody.standFacing(body, x or view.facingX, z or view.facingZ)
	elseif action == "look" then
		local angle = math.rad(view.now * Config.detection.lookTurnRate)
		EnemyBody.standFacing(body, math.cos(angle), math.sin(angle))
	else
		local x, z = AimMath.horizontal(enemy.home.LookVector.X, enemy.home.LookVector.Z)
		EnemyBody.standFacing(body, x or view.facingX, z or view.facingZ)
	end
	EnemyBody.updateRun(body, lungeSpeed)
end

local function updateEnemy(enemy: Enemy, living: { LivingPlayer }, now: number, deltaTime: number)
	if enemy.state.mode == "defeated" then
		updateDefeated(enemy, now)
		return
	end
	local body = enemy.body
	-- Parts that fall off the map are removed by Roblox
	if not body or not body.root:IsDescendantOf(Workspace) then
		apply(enemy, EnemyState.defeat(enemy.state, now))
		return
	end

	local view = look(enemy, body.root, living, now)
	local previous = enemy.state
	local state, hits = EnemyState.update(previous, view, enemy.definition, Config.home, Config.detection)
	apply(enemy, state)
	for _, id in hits do
		local player = findPlayer(id, living)
		local target = player and Players:GetPlayerByUserId(id)
		if player and target then
			-- Only a swing that was already going can land
			local swing = previous.swing :: EnemySwing.Swing
			local attack = EnemySwing.attackOf(swing, enemy.definition.attacks, enemy.definition.swing)
			local facing = player.root.CFrame.LookVector
			local lookX, lookZ = AimMath.horizontal(facing.X, facing.Z)
			local offset = body.root.Position - player.root.Position
			table.insert(pendingHits, {
				enemy = enemy,
				attacker = body.root,
				lookX = lookX or 0,
				lookZ = lookZ or -1,
				toX = offset.X,
				toZ = offset.Z,
				at = EnemySwing.hitAt(swing, attack),
				player = target,
				humanoid = player.humanoid,
				damage = attack.damage,
				kind = attack.kind,
			})
		end
	end
	if EnemyState.teleportsHome(previous, state, view.homeDistance, Config.home) then
		EnemyBody.teleport(body, enemy.home)
		return -- the view is from where it was
	end
	act(enemy, body, view, living, deltaTime)
end

-- Damages for the swings whose wait is over, unless the player answered the blade as its kind asks; see AttackKinds.
-- The wait goes on even if the enemy is gone by then, because its blow had already landed.
local function judgeHits(now: number)
	local due, waiting = HitWait.split(pendingHits, now, DodgeConfig.lateWait)
	pendingHits = waiting
	for _, hit in due do
		local verdict = AttackKinds.judge(
			hit.kind,
			DodgeService.isInvulnerable(hit.player, hit.at),
			GuardService.judge(hit.player, hit.at, hit.lookX, hit.lookZ, hit.toX, hit.toZ),
			now < hit.at + DodgeConfig.lateWait + GuardConfig.parryLate
		)
		if verdict == "parry" or verdict == "block" then
			GuardService.report(hit.player, hit.attacker, verdict, hit.damage)
			if verdict == "parry" and enemies[hit.enemy] then
				apply(hit.enemy, EnemyState.parried(hit.enemy.state, now, GuardConfig.parryStagger))
				local body = hit.enemy.body
				if body and hit.enemy.state.mode == "flinch" then
					local speed = ReactionConfig.enemy.parriedLength / GuardConfig.parryStagger
					EnemyBody.react(body, "parried", speed)
				end
			end
		elseif verdict == "wait" then
			table.insert(pendingHits, hit) -- a parry pressed just after the blade may still be on its way
		elseif verdict == "hit" then
			-- The humanoid from that moment, so a hit never carries over to a new life
			hit.humanoid.Health = math.max(0, hit.humanoid.Health - hit.damage)
			if hit.humanoid.Health > 0 then
				showHit(hit)
			end
		end
	end
end

local function findDefinition(model: Model): EnemyTypes.EnemyDefinition?
	local id = model:GetAttribute(Config.typeAttribute)
	local definition = if type(id) == "string" then EnemyRegistry.get(id) else nil
	return if definition then AttackKinds.definitionFor(definition, Config.variedAttacks) else nil
end

local function add(instance: Instance)
	if instance:IsA("Model") and bodies[instance] then
		return -- one of ours, which spawnBody has just tagged
	elseif not instance:IsDescendantOf(Workspace) then
		return -- a copy kept elsewhere, or a body that is already gone again
	elseif not instance:IsA("Model") then
		warn(`{instance:GetFullName()} is tagged {Config.tag} but is not a Model`)
		return
	end

	local name = instance:GetFullName()
	local definition = findDefinition(instance)
	if not definition then
		local value = tostring(instance:GetAttribute(Config.typeAttribute))
		warn(`{name}: {Config.typeAttribute} is "{value}", which is not an enemy type. See docs/systems/enemy.md`)
		return
	end
	local problems = EnemyBody.problems(instance)
	if #problems > 0 then
		for _, problem in problems do
			warn(`{name} is skipped: {problem}. See docs/systems/enemy.md`)
		end
		return
	end

	created += 1
	local enemy: Enemy = {
		source = `enemy:{created}`,
		definition = definition,
		template = EnemyBody.makeTemplate(instance),
		home = instance:GetPivot(),
		homeRoot = (instance.PrimaryPart :: BasePart).Position,
		parent = instance.Parent :: Instance,
		state = EnemyState.new(definition),
		swings = 0,
		lunged = 0,
		body = nil,
	}
	enemies[enemy] = true
	-- The first body is a copy too, so every life starts the same
	instance:Destroy()
	spawnBody(enemy)
end

local function onUntagged(instance: Instance)
	local enemy = bodies[instance :: Model]
	if not enemy then
		return
	elseif instance:IsDescendantOf(Workspace) then
		remove(enemy) -- only the tag was taken off
	else
		apply(enemy, EnemyState.defeat(enemy.state, os.clock())) -- the body is lost, and comes back like any other
	end
end

function EnemyService.start()
	AttackService.onAttack(makeNoise)
	DodgeService.onDodge(makeNoise)
	Players.PlayerRemoving:Connect(function(player)
		noisyAt[player.UserId] = nil
		running[player.UserId] = nil
	end)
	CollectionService:GetInstanceAddedSignal(Config.tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Config.tag):Connect(onUntagged)
	for _, instance in CollectionService:GetTagged(Config.tag) do
		add(instance)
	end

	local elapsed = 0
	local sinceSample = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		sinceSample += deltaTime
		if sinceSample >= Config.detection.hearing.sampleTime then
			sampleRunning(sinceSample)
			sinceSample = 0
		end
		judgeHits(os.clock())
		elapsed += deltaTime
		local due = elapsed >= Config.updateInterval
		if due then
			elapsed = 0
		end
		local living: { LivingPlayer }? = nil
		for enemy in table.clone(enemies) do -- a copy, because an update can remove one
			-- A swing turns, lunges and hits every frame; the rest can wait
			if due or enemy.state.swing then
				living = living or findLivingPlayers()
				updateEnemy(enemy, living :: { LivingPlayer }, os.clock(), deltaTime)
			end
		end
	end)
end

return EnemyService
