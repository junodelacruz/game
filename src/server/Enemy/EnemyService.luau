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
local KnockbackConfig = require(ReplicatedStorage.Shared.Config.Knockback)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local Knockback = require(ReplicatedStorage.Shared.Combat.Knockback)
local HitPlan = require(ReplicatedStorage.Shared.Attack.HitPlan)
local AttackKinds = require(ReplicatedStorage.Shared.Enemy.AttackKinds)
local EnemyRegistry = require(ReplicatedStorage.Shared.Enemy.EnemyRegistry)
local EnemyTypes = require(ReplicatedStorage.Shared.Enemy.Types)
local ReactionConfig = require(ReplicatedStorage.Shared.Config.Reactions)
local ReactionRules = require(ReplicatedStorage.Shared.Combat.ReactionRules)
local StunConfig = require(ReplicatedStorage.Shared.Config.Stun)
local DodgeConfig = require(ReplicatedStorage.Shared.Config.Dodge)
local FinisherConfig = require(ReplicatedStorage.Shared.Config.Finisher)
local FinisherRules = require(ReplicatedStorage.Shared.Finisher.FinisherRules)
local DeathRules = require(ReplicatedStorage.Shared.Death.DeathRules)
local AttackConfig = require(ReplicatedStorage.Shared.Config.Attack)
local GuardConfig = require(ReplicatedStorage.Shared.Config.Guard)
local DodgeService = require(script.Parent.Parent.Dodge.DodgeService)
local GuardService = require(script.Parent.Parent.Guard.GuardService)
local AttackService = require(script.Parent.Parent.Attack.AttackService)
local CombatModeService = require(script.Parent.Parent.CombatMode.CombatModeService)
local DamageTargets = require(script.Parent.Parent.Combat.DamageTargets)
local PlayerKnockback = require(script.Parent.Parent.Combat.PlayerKnockback)
local AttackTurns = require(script.Parent.AttackTurns)
local Detection = require(script.Parent.Detection)
local EnemyDodge = require(script.Parent.EnemyDodge)
local EnemyGuard = require(script.Parent.EnemyGuard)
local Footwork = require(script.Parent.Footwork)
local Stagger = require(script.Parent.Parent.Guard.Stagger)
local HitWait = require(script.Parent.Parent.Combat.HitWait)
local LineOfSight = require(script.Parent.Parent.Combat.LineOfSight)
local EnemyBody = require(script.Parent.EnemyBody)
local StaggerMeter = require(script.Parent.Parent.Combat.StaggerMeter)
local StunRules = require(script.Parent.Parent.Combat.StunRules)
local EnemyState = require(script.Parent.EnemyState)
local EnemySwing = require(script.Parent.EnemySwing)
local Route = require(script.Parent.Route)
local Finishing = require(script.Parent.Parent.Finisher.Finishing)

local EnemyService = {}

type Enemy = {
	number: number, -- in the order they were added
	attacks: number, -- begun in all its lives, a combo as one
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
	wayX: number, -- the way it circles, turning smoothly
	wayZ: number,
	rollFrom: number?, -- the roll being carried out
	rollWay: Vector3,
	rolled: number, -- the share of its distance already covered
	push: Knockback.Push?, -- a blow's push under way
}

type LivingPlayer = { id: number, humanoid: Humanoid, root: BasePart }

-- A swing that reached a player, waiting to see if they dodged or guarded in time
type PendingHit = {
	at: number,
	wait: number, -- how long after the blade this player's press may still arrive; see HitWait.forPing
	player: Player,
	humanoid: Humanoid,
	damage: number,
	kind: AttackKinds.Kind?,
	breaksGuard: boolean?,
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
local turns = AttackTurns.new()
local generator = Random.new()

-- What enemies can hear, by UserId
local running: { [number]: boolean } = {}
local noisyAt: { [number]: number } = {} -- the last swing or roll
local sampled: { [number]: Vector3 } = {}
local attackedAt: { [number]: number } = {} -- the last swing, for openings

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
			attackedAgo = if attackedAt[player.id] then now - attackedAt[player.id] else nil,
			guardedFor = if instance then GuardService.heldFor(instance, now) else nil,
			staggered = instance ~= nil and (Stagger.isStaggered(instance) or Stagger.isRecovering(instance)),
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

-- How full its stagger meter is, for clients to draw
local function showMeter(body: EnemyBody.Body, state: EnemyState.State, rules: StaggerMeter.Rules?)
	local meter = state.stagger
	if not meter or not rules then
		return
	end
	local share = math.floor(StaggerMeter.advance(meter, os.clock(), rules).value / rules.max * 20) / 20
	if body.model:GetAttribute(Config.staggerMeterAttribute) ~= share then
		body.model:SetAttribute(Config.staggerMeterAttribute, share)
	end
end

local function finisherOpenUntil(enemy: Enemy, state: EnemyState.State, now: number): number?
	return FinisherRules.openUntil({
		mode = state.mode,
		health = state.health,
		maxHealth = enemy.definition.maxHealth,
		finishing = EnemyState.isBeingFinished(state, now),
	}, FinisherConfig)
end

-- Says until when a finisher is allowed, for the clients' cue
local function showFinisher(enemy: Enemy, body: EnemyBody.Body, state: EnemyState.State)
	local now = os.clock()
	local untilTime = finisherOpenUntil(enemy, state, now)
	local shown = if untilTime then Workspace:GetServerTimeNow() + untilTime - now else nil
	local current = body.model:GetAttribute(FinisherConfig.openAttribute)
	-- The clocks differ a little each time they are read, which is not a change
	if shown and type(current) == "number" and (current == shown or math.abs(current - shown) < 0.05) then
		return
	end
	body.model:SetAttribute(FinisherConfig.openAttribute, shown)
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
	if state.stunUntil and state.stunUntil ~= previous.stunUntil then
		local untilTime = Workspace:GetServerTimeNow() + state.stunUntil - os.clock()
		body.model:SetAttribute(StunConfig.untilAttribute, untilTime)
	end
	if state.health ~= previous.health then
		body.model:SetAttribute(DamageableConfig.healthAttribute, state.health)
	end
	showMeter(body, state, enemy.definition.stagger)
	showFinisher(enemy, body, state)
	if enemy.rollFrom and (not state.dodge or state.dodge.from ~= enemy.rollFrom) then
		EnemyBody.stopRoll(body) -- a blow cut it short
		enemy.rollFrom = nil
	end
	if state.mode == "defeated" then
		DamageTargets.unregister(body.model)
		EnemyBody.endSwing(body)
		if FinisherRules.staysDown(previous.finishing, FinisherConfig.clips.enemy) and body.humanoid.Health > 0 then
			-- The clip's own length, once it has loaded: a shorter one would run out and stand the body up
			local length = body.finished.Length
			local holdAfter = DeathRules.holdAfter(
				if length > 0 then length else FinisherConfig.enemyLength,
				FinisherConfig.defeatTime,
				FinisherConfig.clips.fadeInTime
			)
			EnemyBody.lieDead(body, body.finished, holdAfter)
		elseif body.dying and body.humanoid.Health > 0 then
			EnemyBody.die(body, body.dying)
		else
			EnemyBody.fallApart(body)
		end
		return
	end

	local swing, before = state.swing, previous.swing
	-- A follow-up in a combo replaces the swing before it
	if swing and (not before or swing.startedAt ~= before.startedAt) then
		enemy.swings += 1
		if swing.step == 1 then
			enemy.attacks += 1
		end
		enemy.lunged = 0
		EnemyBody.setGuard(body, false)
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

-- Shows how a hit from attackerRoot, which took the health from before, landed on the body. reel is how long a hit
-- that stunned it, or left it recovering, holds it; nil for any other.
local function react(enemy: Enemy, before: EnemyState.State, reel: number?, attackerRoot: BasePart)
	local body, state = enemy.body, enemy.state
	if not body or state.mode == "defeated" or state.health == before.health then
		return
	end
	local facing, offset = body.root.CFrame.LookVector, attackerRoot.Position - body.root.Position
	local lookX, lookZ = AimMath.horizontal(facing.X, facing.Z)
	local direction =
		ReactionRules.direction(lookX or 0, lookZ or -1, offset.X, offset.Z, ReactionConfig.frontHalfAngle)
	local reaction = ReactionRules.enemy(reel ~= nil, state.mode == "flinch" and before.mode ~= "flinch", direction)
	if reaction then
		local speed = if reel then ReactionConfig.staggerLength / math.max(0.1, reel) else 1
		EnemyBody.react(body, reaction, speed)
	end
end

-- Tells the player's own client which hit reaction to play
local function showHit(hit: PendingHit)
	local direction = ReactionRules.direction(hit.lookX, hit.lookZ, hit.toX, hit.toZ, ReactionConfig.frontHalfAngle)
	local config = ReactionConfig.player
	hit.player:SetAttribute(config.clipAttribute, direction)
	hit.player:SetAttribute(config.timeAttribute, Workspace:GetServerTimeNow())
end

-- x, z is the way of the push, one long
local function pushEnemy(enemy: Enemy, kind: Knockback.Kind?, x: number?, z: number?)
	if not kind or not x or not z or not enemy.body or enemy.state.mode == "defeated" then
		return
	end
	-- Enemies have no recoil of their own
	local distance = if kind == "recoil" then 0 else KnockbackConfig.enemy[kind]
	enemy.push = Knockback.start(enemy.push, x, z, distance, os.clock(), KnockbackConfig.duration)
end

-- A player's blow has pushed the two apart, as far as what came of it asks
local function knockBack(
	enemy: Enemy,
	attacker: Player,
	root: BasePart,
	outcome: EnemyGuard.Outcome?,
	reeling: boolean,
	hurt: boolean,
	parryStunned: boolean
)
	local body = enemy.body
	if not body then
		return
	end
	local at, from = body.root.Position, root.Position
	local x, z = Knockback.away(from.X, from.Z, at.X, at.Z)
	if not x or not z then
		return
	end
	pushEnemy(enemy, Knockback.enemyKind(outcome, reeling, hurt, enemy.state.swing ~= nil), x, z)
	PlayerKnockback.push(attacker, Knockback.attackerKind(outcome, parryStunned, hurt), -x, -z)
end

local function pushOn(enemy: Enemy, now: number)
	local push, body = enemy.push, enemy.body
	if not push then
		return
	end
	if not body or enemy.state.mode == "defeated" then
		enemy.push = nil
		return
	end
	local left, x, z = Knockback.advance(push, now)
	enemy.push = left
	EnemyBody.push(body, Vector3.new(x, 0, z))
end

-- A player's blow has reached it: its guard may stop it
local function onHit(
	enemy: Enemy,
	body: EnemyBody.Body,
	amount: number,
	attacker: Player,
	traits: DamageTargets.Traits?
)
	local share = if traits then traits.charged else nil
	local charged = share ~= nil
	local character = attacker.Character
	local found = character and character:FindFirstChild("HumanoidRootPart")
	local root = if found and found:IsA("BasePart") then found else nil
	local covered = false
	local rules = enemy.definition.guard
	if root and rules then
		local facing = body.root.CFrame.LookVector
		local facingX, facingZ = AimMath.horizontal(facing.X, facing.Z)
		local offset = root.Position - body.root.Position
		covered = EnemyGuard.covers(facingX or 0, facingZ or -1, offset.X, offset.Z, rules)
	end
	local previous = enemy.state
	local recovery = if charged then AttackConfig.charge.recovery else nil
	local state, outcome, staggered =
		EnemyState.struck(previous, amount, covered, os.clock(), enemy.definition, StunConfig.immunity, recovery, share)
	-- A hit tells it who is there, unless the hit did nothing
	if state ~= previous and root then
		local at = root.Position
		state = EnemyState.alert(state, attacker.UserId, { x = at.X, y = at.Y, z = at.Z }, Config.detection)
	end
	local stunned = staggered and not outcome -- a broken guard is shown below
	-- A full charge does not stun; the dash swing's hits do, under the damage or not
	local heavy = HitPlan.stuns(amount, ReactionConfig.enemy.heavyDamage, if traits then traits.heavy else nil, charged)
	if not outcome and state.health < previous.health and heavy then
		local after = EnemyState.stun(state, os.clock(), StunConfig.heavyHit, StunConfig.immunity, enemy.definition)
		stunned = stunned or after ~= state
		state = after
	end
	apply(enemy, state)
	local reel: number? = nil
	local parryStunned = false
	if root then
		if stunned then
			reel = (enemy.state.stunUntil or 0) - os.clock()
		elseif charged and not outcome and not enemy.state.swing then
			reel = recovery
		end
		react(enemy, previous, reel, root) -- nothing if the guard stopped it
	end
	if stunned and enemy.body == body then
		GuardService.show(body.model, root, StunConfig.outcome)
	end
	if outcome and enemy.body == body then
		local stagger = enemy.definition.stagger
		EnemyBody.playGuard(body, outcome, if stagger then stagger.stunTime else GuardConfig.stagger.stunTime)
		GuardService.show(body.model, root, if outcome == "break" then "broken" else outcome)
		if outcome == "break" then
			GuardService.show(body.model, root, StunConfig.outcome)
		end
		if outcome == "parry" then
			parryStunned = GuardService.parriedByEnemy(attacker)
		end
	end
	if root then
		local hurt = enemy.state.health < previous.health
		knockBack(enemy, attacker, root, outcome, reel ~= nil, hurt, parryStunned)
	end
end

local function spawnBody(enemy: Enemy)
	hideBody(enemy)
	local body = EnemyBody.create(enemy.template, enemy.home, enemy.parent, enemy.definition)
	local model = body.model
	enemy.body = body
	enemy.swings = 0
	enemy.lunged = 0
	enemy.rollFrom = nil
	enemy.push = nil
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
	DamageTargets.register(model, function(amount, attacker, traits)
		onHit(enemy, body, amount, attacker, traits)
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
	local lying = enemy.body ~= nil and enemy.body.lying
	if not lying and not EnemyState.isVisible(enemy.state, now, Config.defeatedVisibleTime) then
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

-- Carries a roll on, facing the way it goes. It picks the first way that is clear, and slide stops it at a wall or a
-- ledge that turns up on the way.
local function rollOn(enemy: Enemy, body: EnemyBody.Body, target: LivingPlayer?, now: number)
	local dodge, rules = enemy.state.dodge, enemy.definition.dodge
	if not dodge or not rules then
		return
	end
	if enemy.rollFrom ~= dodge.from then
		local offset = if target then target.root.Position - body.root.Position else body.root.CFrame.LookVector
		local chosen: Vector3? = nil
		for _, way in EnemyDodge.ways(dodge, offset.X, offset.Z) do
			local direction = Vector3.new(way.x, 0, way.z)
			if EnemyBody.isClear(body, direction * rules.distance) then
				chosen = direction
				break
			end
		end
		if not chosen then
			apply(enemy, EnemyState.cannotDodge(enemy.state, now, enemy.definition))
			return
		end
		enemy.rollFrom, enemy.rollWay, enemy.rolled = dodge.from, chosen, 0
		EnemyBody.roll(body, rules.duration)
	end
	EnemyBody.standFacing(body, enemy.rollWay.X, enemy.rollWay.Z)
	local share = EnemyDodge.share(dodge, now, rules)
	EnemyBody.slide(body, enemy.rollWay * rules.distance * (share - enemy.rolled))
	enemy.rolled = share
end

-- Strafes around its target, turning the way it goes smoothly. Against a wall or a ledge it goes the other way.
local function circle(
	enemy: Enemy,
	body: EnemyBody.Body,
	view: EnemyState.View,
	target: LivingPlayer,
	deltaTime: number
)
	local footwork, rules = enemy.state.footwork, enemy.definition.footwork
	if not footwork or not rules then
		return
	end
	local offset = target.root.Position - body.root.Position
	local wantedX, wantedZ = Footwork.direction(footwork, view.now, offset.X, offset.Z, rules)
	enemy.wayX, enemy.wayZ = Footwork.smooth(enemy.wayX, enemy.wayZ, wantedX, wantedZ, rules.acceleration * deltaTime)
	local x, z = AimMath.horizontal(offset.X, offset.Z)
	local way = Vector3.new(enemy.wayX, 0, enemy.wayZ)
	if not EnemyBody.circle(body, way, rules.speed, x or view.facingX, z or view.facingZ) then
		enemy.wayX, enemy.wayZ = 0, 0
		apply(enemy, EnemyState.blockedWay(enemy.state, view.now, enemy.definition, random))
	end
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
	local guard, guardRules = state.guard, enemy.definition.guard
	if guard and guardRules then
		EnemyBody.setGuard(body, EnemyGuard.isUp(guard, view.now))
	end
	showMeter(body, state, enemy.definition.stagger)
	if action ~= "circle" then
		enemy.wayX, enemy.wayZ = 0, 0
	end
	if action == "dodge" then
		rollOn(enemy, body, target, view.now)
	elseif action == "stunned" then
		-- It neither walks nor turns after its target
		local facing = body.root.CFrame.LookVector
		EnemyBody.standFacing(body, facing.X, facing.Z)
	elseif action == "circle" and target then
		circle(enemy, body, view, target, deltaTime)
	elseif action == "chase" and target then
		-- With a detection meter it only knows where it last saw or heard them
		EnemyBody.walkTo(body, lastSeen or target.root.Position, view.now)
	elseif action == "home" then
		EnemyBody.walkTo(body, enemy.homeRoot, view.now)
	elseif action == "swing" and state.swing then
		lungeSpeed = swingOn(enemy, body, state.swing, target, view.now) / deltaTime
	elseif (action == "face" or action == "guard") and target then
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
	-- With the sword clips every client plays them itself, by the way it moves; see EnemyMoveView
	if not Config.swordMovement then
		EnemyBody.updateRun(body, lungeSpeed)
	end
end

-- Says who may attack whom now
local function updateTurns(living: { LivingPlayer }, now: number)
	local fighters: { AttackTurns.Fighter } = {}
	for enemy in enemies do
		local state, body = enemy.state, enemy.body
		local mode = state.mode
		local player = findPlayer(state.target, living)
		if body and player and (mode == "chase" or mode == "swing" or mode == "flinch") then
			local offset = player.root.Position - body.root.Position
			table.insert(fighters, {
				id = enemy.number,
				target = player.id,
				able = not StunRules.isStunned(state.stunUntil, now),
				near = Vector2.new(offset.X, offset.Z).Magnitude <= Config.turns.nearRange,
				swinging = state.swing ~= nil,
				attacks = enemy.attacks,
				urgent = state.punished == true,
			})
		end
	end
	table.sort(fighters, function(a, b)
		return a.id < b.id
	end)
	turns = AttackTurns.update(turns, now, fighters, Config.turns, random)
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
	local targetId = enemy.state.target
	view.waiting = Config.takeTurns and targetId ~= nil and not AttackTurns.mayAttack(turns, targetId, enemy.number)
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
				wait = HitWait.forPing(target:GetNetworkPing(), DodgeConfig.lateMargin, DodgeConfig.lateWait),
				player = target,
				humanoid = player.humanoid,
				damage = attack.damage,
				kind = attack.kind,
				breaksGuard = attack.breaksGuard,
			})
		end
	end
	if EnemyState.teleportsHome(previous, state, view.homeDistance, Config.home) then
		enemy.push = nil
		EnemyBody.teleport(body, enemy.home)
		return -- the view is from where it was
	end
	act(enemy, body, view, living, deltaTime)
end

-- Damages for the swings whose wait is over, unless the player answered the blade as its kind asks; see AttackKinds.
-- The wait goes on even if the enemy is gone by then, because its blow had already landed.
local function judgeHits(now: number)
	local due, waiting = HitWait.split(pendingHits, now)
	pendingHits = waiting
	for _, hit in due do
		if Finishing.isActive(hit.player, hit.at) then
			continue -- nothing reaches a player in a finisher
		end
		local verdict = AttackKinds.judge(
			hit.kind,
			DodgeService.isInvulnerable(hit.player, hit.at),
			GuardService.judge(hit.player, hit.at, hit.lookX, hit.lookZ, hit.toX, hit.toZ),
			now < hit.at + hit.wait + GuardConfig.parryLate
		)
		if verdict == "parry" or verdict == "block" then
			local broke = GuardService.report(hit.player, hit.attacker, verdict, hit.damage, hit.breaksGuard)
			-- toX, toZ points to the enemy, so the player is pushed the other way
			local awayX, awayZ = Knockback.away(hit.toX, hit.toZ, 0, 0)
			if verdict == "block" then
				PlayerKnockback.push(hit.player, if broke then "stagger" else "block", awayX, awayZ)
			end
			if verdict == "parry" and enemies[hit.enemy] then
				local state, staggered = EnemyState.parried(
					hit.enemy.state,
					now,
					GuardConfig.parryRecovery,
					hit.enemy.definition,
					StunConfig.immunity
				)
				local previous = hit.enemy.state
				apply(hit.enemy, state)
				if state ~= previous and awayX and awayZ then
					pushEnemy(hit.enemy, if staggered then "stagger" else "parried", -awayX, -awayZ)
				end
				local body = hit.enemy.body
				if body and hit.enemy.state.mode == "flinch" then
					local stagger = hit.enemy.definition.stagger
					if staggered and stagger then
						EnemyBody.react(body, "stagger", ReactionConfig.staggerLength / stagger.stunTime)
						GuardService.show(body.model, hit.attacker, StunConfig.outcome)
					else
						local speed = ReactionConfig.enemy.parriedLength / GuardConfig.parryRecovery
						EnemyBody.react(body, "parried", speed)
					end
				end
			end
		elseif verdict == "wait" then
			table.insert(pendingHits, hit) -- a parry pressed just after the blade may still be on its way
		elseif verdict == "hit" then
			-- The humanoid from that moment, so a hit never carries over to a new life
			hit.humanoid.Health = math.max(0, hit.humanoid.Health - hit.damage)
			if hit.humanoid.Health > 0 then
				local heavy = hit.damage >= ReactionConfig.player.heavyDamage
				-- A stun, from the full meter or a heavy hit, shows the stagger by itself; without one it is a flinch
				local staggered = GuardService.hit(hit.player, hit.damage)
				local stunned = staggered or (heavy and GuardService.stunByHit(hit.player))
				if not stunned then
					showHit(hit)
				end
				local awayX, awayZ = Knockback.away(hit.toX, hit.toZ, 0, 0)
				PlayerKnockback.push(hit.player, if stunned then "stagger" else "hit", awayX, awayZ)
			end
		end
	end
end

local function findDefinition(model: Model): EnemyTypes.EnemyDefinition?
	local id = model:GetAttribute(Config.typeAttribute)
	local definition = if type(id) == "string" then EnemyRegistry.get(id) else nil
	return if definition then AttackKinds.definitionFor(definition, Config) else nil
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
		number = created,
		attacks = 0,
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
		wayX = 0,
		wayZ = 0,
		rollFrom = nil,
		rollWay = Vector3.zero,
		rolled = 0,
		push = nil,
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

-- A player has begun a swing: the enemies that fight them may guard
local function onPlayerAttack(player: Player)
	makeNoise(player)
	local now = os.clock()
	attackedAt[player.UserId] = now
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	for enemy in enemies do
		local body = enemy.body
		if body and enemy.state.target == player.UserId then
			local offset = root.Position - body.root.Position
			local facing = body.root.CFrame.LookVector
			local x, z = AimMath.horizontal(facing.X, facing.Z)
			local state = EnemyState.threatened(
				enemy.state,
				player.UserId,
				offset.X,
				offset.Z,
				x or 0,
				z or -1,
				now,
				enemy.definition,
				random
			)
			apply(enemy, state)
		end
	end
end

-- Where the enemy with this body is, if a finisher may start on it now
function EnemyService.finishablePosition(model: Model, now: number): Vector3?
	local enemy = bodies[model]
	local body = enemy and enemy.body
	if not enemy or not body or not finisherOpenUntil(enemy, enemy.state, now) then
		return nil
	end
	return body.root.Position
end

-- Holds it facing the attacker at from, and tells every client that the finisher has begun. Only after
-- finishablePosition said it may.
function EnemyService.beginFinisher(model: Model, attacker: Player, from: Vector3)
	local enemy = bodies[model]
	local body = enemy and enemy.body
	if not enemy or not body then
		return
	end
	apply(enemy, EnemyState.finish(enemy.state, os.clock(), FinisherConfig.duration))
	enemy.push = nil
	model:SetAttribute(StunConfig.untilAttribute, nil) -- no stars over it now
	local offset = from - body.root.Position
	local x, z = AimMath.horizontal(offset.X, offset.Z)
	local facing = body.root.CFrame.LookVector
	EnemyBody.beFinished(body, x or facing.X, z or facing.Z)
	model:SetAttribute(FinisherConfig.byAttribute, attacker.UserId)
	model:SetAttribute(FinisherConfig.startedAttribute, Workspace:GetServerTimeNow())
end

-- The blow has landed: defeated, if it is still the one being finished
function EnemyService.completeFinisher(model: Model)
	local enemy = bodies[model]
	if enemy and enemy.state.finishing then
		apply(enemy, EnemyState.defeat(enemy.state, os.clock()))
	end
end

function EnemyService.start()
	AttackService.onAttack(onPlayerAttack)
	DodgeService.onDodge(makeNoise)
	Players.PlayerRemoving:Connect(function(player)
		noisyAt[player.UserId] = nil
		running[player.UserId] = nil
		attackedAt[player.UserId] = nil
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
		local living = findLivingPlayers()
		if Config.takeTurns then
			updateTurns(living, os.clock())
		end
		for enemy in table.clone(enemies) do -- a copy, because an update can remove one
			-- A swing turns, lunges and hits every frame, and footwork and a guard must be smooth; the rest can wait
			pushOn(enemy, os.clock())
			local state = enemy.state
			local fighting = state.mode == "chase" and state.footwork ~= nil
			local guarding = state.guard ~= nil and EnemyGuard.isBusy(state.guard, os.clock())
			local dodge, rules = state.dodge, enemy.definition.dodge
			local rolling = dodge ~= nil and rules ~= nil and EnemyDodge.isBusy(dodge, os.clock(), rules)
			if due or state.swing or fighting or guarding or rolling then
				updateEnemy(enemy, living, os.clock(), deltaTime)
			end
		end
	end)
end

return EnemyService
