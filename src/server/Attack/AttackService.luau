--!strict
-- Takes attack, charge and dash requests and decides what they hit. The rules live in AttackState, ChargeRules,
-- DashRules and HitShape.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Attack)
local CombatModeConfig = require(ReplicatedStorage.Shared.Config.CombatMode)
local DodgeConfig = require(ReplicatedStorage.Shared.Config.Dodge)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local ChargeRules = require(ReplicatedStorage.Shared.Attack.ChargeRules)
local ComboRules = require(ReplicatedStorage.Shared.Attack.ComboRules)
local DashRules = require(ReplicatedStorage.Shared.Attack.DashRules)
local HitPlan = require(ReplicatedStorage.Shared.Attack.HitPlan)
local AttackState = require(script.Parent.AttackState)
local DamageTargets = require(script.Parent.Parent.Combat.DamageTargets)
local DodgeService = require(script.Parent.Parent.Dodge.DodgeService)
local DummyService = require(script.Parent.DummyService)
local HitShape = require(script.Parent.HitShape)
local RunWatch = require(script.Parent.RunWatch)
local LineOfSight = require(script.Parent.Parent.Combat.LineOfSight)
local SwordService = require(script.Parent.Parent.Sword.SwordService)
local Stagger = require(script.Parent.Parent.Guard.Stagger)
local Finishing = require(script.Parent.Parent.Finisher.Finishing)

local SLACK = { early = Config.cooldownSlack, late = Config.combo.lateSlack }

local AttackService = {}

local states: { [Player]: AttackState.State } = {}
local listeners: { (Player) -> () } = {}
-- Kept apart from the states, so that no roll or death resets the cooldown
local dashedAt: { [Player]: number } = {}

local function allows(last: AttackState.Last?, step: unknown, now: number): boolean
	return ComboRules.allows(last, step, now, Config.combo, SLACK)
end

local function afterRoll(last: AttackState.Last?): AttackState.Last?
	return ComboRules.afterRoll(last, os.clock(), Config.combo, DodgeConfig.duration)
end

-- The root part of a living character, or nil
local function findRoot(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root
end

-- Along the way the character faces. The client owns that, as it did the aim.
local function hit(
	attacker: Player,
	root: BasePart,
	damage: number,
	shape: HitShape.Shape,
	traits: DamageTargets.Traits?
)
	local look = root.CFrame.LookVector
	local forwardX, forwardZ = AimMath.horizontal(look.X, look.Z)
	if not forwardX or not forwardZ then
		return
	end
	for _, target in DamageTargets.getTargets() do
		local offset = target.position - root.Position
		local inside = HitShape.contains(offset.X, offset.Y, offset.Z, forwardX, forwardZ, shape)
		-- The rays come last, so only targets within reach cost any
		if inside and LineOfSight.isClear(root.Position, target.position) then
			DamageTargets.damage(target.model, damage, attacker, traits)
		end
	end
end

local function isReady(player: Player): boolean
	return player:GetAttribute(CombatModeConfig.combatAttribute) == true
		and findRoot(player) ~= nil
		and SwordService.isReady(player)
		and not DodgeService.isRolling(player)
		and not Stagger.isStaggered(player)
		and not Stagger.isRecovering(player)
		and not Finishing.isActive(player, os.clock())
end

local function started(player: Player)
	RunWatch.reset(player)
	for _, listener in listeners do
		listener(player)
	end
end

-- Damages what is inside the arc after delay, unless the swing is cancelled before. more is true if the swing has
-- another hit to come.
local function landAfter(
	player: Player,
	swing: AttackState.Swing,
	delay: number,
	damage: number,
	shape: HitShape.Shape?,
	traits: DamageTargets.Traits?,
	more: boolean?
)
	task.delay(delay, function()
		local current = states[player]
		if not current then
			return
		end
		-- Where the attacker is and faces now, not at the click
		local root = findRoot(player)
		local after, landed = AttackState.land(current, swing, root ~= nil and SwordService.isReady(player), more)
		states[player] = after
		if landed and root then
			hit(player, root, damage, shape or Config, traits)
		end
	end)
end

local function onAttack(player: Player, step: unknown)
	local previous = states[player]
	if not previous then
		return
	end
	local state = AttackState.request(previous, isReady(player), step, os.clock(), allows)
	if state == previous then
		return
	end
	states[player] = state
	started(player)

	local swing = state.swing :: AttackState.Swing
	local attack = Config.combo.hits[swing.step]
	landAfter(player, swing, attack.hitTime, attack.damage)
end

local function longEnough(held: number): boolean
	return ChargeRules.longEnough(held, Config.charge.holdTime, Config.cooldownSlack)
end

local function afterCharge(now: number): AttackState.Last
	return ComboRules.afterCharge(now, Config.combo, Config.charge.release.duration)
end

-- True as the button is kept down, false as it is let go. How long it was held is measured here.
local function onCharge(player: Player, charging: unknown)
	local previous = states[player]
	if not previous or type(charging) ~= "boolean" then
		return
	end
	local now = os.clock()
	if charging then
		states[player] = AttackState.charge(previous, isReady(player), now, longEnough)
		return
	end
	local release = Config.charge.release
	local state, held = AttackState.release(previous, isReady(player), now, longEnough, afterCharge, release.recoverAt)
	if not held then
		return
	end
	states[player] = state
	started(player)
	local damage = ChargeRules.damage(held, Config.charge, Config.cooldownSlack, Config.combo.hits[1].damage)
	local full = damage == Config.charge.damage
	for index, blow in release.hits do
		local traits = if full then { charged = HitPlan.share(release.hits, index) } else nil
		local part = HitPlan.damage(release.hits, index, damage)
		landAfter(player, state.swing :: AttackState.Swing, blow.time, part, blow, traits, index < #release.hits)
	end
end

local function afterDash(now: number): AttackState.Last
	return ComboRules.afterCharge(now, Config.combo, Config.dash.duration)
end

-- No payload: the run, the cooldown and the hit are all the server's own measurements
local function onDash(player: Player)
	local previous = states[player]
	if not previous then
		return
	end
	local dash = Config.dash
	local now = os.clock()
	local cooled = DashRules.cooldownLeft(dashedAt[player], now, dash.cooldown - Config.cooldownSlack) == 0
	local ready = cooled and isReady(player) and RunWatch.hasRun(player)
	local state = AttackState.dash(previous, ready, now, allows, afterDash, dash.recoverAt)
	if state == previous then
		return
	end
	states[player] = state
	dashedAt[player] = now
	started(player)
	for index, blow in dash.hits do
		local traits = { heavy = blow.heavy }
		landAfter(player, state.swing :: AttackState.Swing, blow.time, blow.damage, blow, traits, index < #dash.hits)
	end
end

local function cancel(player: Player)
	local state = states[player]
	if state then
		states[player] = AttackState.cancel(state, afterRoll)
	end
end

local function onPlayerAdded(player: Player)
	states[player] = AttackState.new()
	player.CharacterAdded:Connect(function()
		local state = states[player]
		if state then
			states[player] = AttackState.respawn(state)
		end
	end)
end

local function createRemotes()
	local folder = Instance.new("Folder")
	folder.Name = Config.remotes.folder

	local attack = Instance.new("RemoteEvent")
	attack.Name = Config.remotes.attack
	attack.Parent = folder
	attack.OnServerEvent:Connect(onAttack)

	local charge = Instance.new("RemoteEvent")
	charge.Name = Config.remotes.charge
	charge.Parent = folder
	charge.OnServerEvent:Connect(onCharge)

	local dash = Instance.new("RemoteEvent")
	dash.Name = Config.remotes.dash
	dash.Parent = folder
	dash.OnServerEvent:Connect(onDash)

	folder.Parent = ReplicatedStorage
end

-- Calls listener at the start of every accepted attack, charged slash and dash swing
function AttackService.onAttack(listener: (Player) -> ())
	table.insert(listeners, listener)
end

-- When the latest swing can be left, in os.clock time; it may be past. Nil if there is none, also while charging,
-- which the guard may cut. A little early, because the next request can arrive early.
function AttackService.swingFreeAt(player: Player): number?
	local state = states[player]
	local last = state and state.last
	if not state or not last then
		return nil
	end
	if state.freeAt then
		return state.freeAt - Config.cooldownSlack
	end
	local swing = Config.combo.hits[last.step]
	local free = swing.chainAt or swing.recoverAt or swing.duration
	return last.startedAt + free - Config.cooldownSlack
end

-- A broken guard: nothing under way lands
function AttackService.stagger(player: Player)
	local state = states[player]
	if state then
		states[player] = AttackState.stagger(state)
	end
end

function AttackService.dropCharge(player: Player)
	local state = states[player]
	if state then
		states[player] = AttackState.dropCharge(state)
	end
end

function AttackService.start()
	DummyService.start()
	RunWatch.start()
	createRemotes()
	DodgeService.onDodge(cancel)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
		dashedAt[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return AttackService
