--!strict
-- Takes attack requests and decides what they hit. The rules live in AttackState and HitShape.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Attack)
local CombatModeConfig = require(ReplicatedStorage.Shared.Config.CombatMode)
local DodgeConfig = require(ReplicatedStorage.Shared.Config.Dodge)
local AimMath = require(ReplicatedStorage.Shared.Attack.AimMath)
local ComboRules = require(ReplicatedStorage.Shared.Attack.ComboRules)
local AttackState = require(script.Parent.AttackState)
local DamageTargets = require(script.Parent.Parent.Combat.DamageTargets)
local DodgeService = require(script.Parent.Parent.Dodge.DodgeService)
local DummyService = require(script.Parent.DummyService)
local HitShape = require(script.Parent.HitShape)
local LineOfSight = require(script.Parent.Parent.Combat.LineOfSight)
local SwordService = require(script.Parent.Parent.Sword.SwordService)

local SLACK = { early = Config.cooldownSlack, late = Config.combo.lateSlack }

local AttackService = {}

local states: { [Player]: AttackState.State } = {}
local listeners: { (Player) -> () } = {}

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
local function hit(attacker: Player, root: BasePart, damage: number)
	local look = root.CFrame.LookVector
	local forwardX, forwardZ = AimMath.horizontal(look.X, look.Z)
	if not forwardX or not forwardZ then
		return
	end
	for _, target in DamageTargets.getTargets() do
		local offset = target.position - root.Position
		local inside = HitShape.contains(offset.X, offset.Y, offset.Z, forwardX, forwardZ, Config)
		-- The rays come last, so only targets within reach cost any
		if inside and LineOfSight.isClear(root.Position, target.position) then
			DamageTargets.damage(target.model, damage, attacker)
		end
	end
end

local function onAttack(player: Player, step: unknown)
	local previous = states[player]
	if not previous then
		return
	end
	local inCombat = player:GetAttribute(CombatModeConfig.combatAttribute) == true
	local ready = inCombat
		and findRoot(player) ~= nil
		and SwordService.isReady(player)
		and not DodgeService.isRolling(player)
	local state = AttackState.request(previous, ready, step, os.clock(), allows)
	if state == previous then
		return
	end
	states[player] = state
	for _, listener in listeners do
		listener(player)
	end

	local swing = state.swing :: AttackState.Swing
	local attack = Config.combo.hits[swing.step]
	task.delay(attack.hitTime, function()
		local current = states[player]
		if not current then
			return
		end
		-- Where the attacker is and faces now, not at the click
		local root = findRoot(player)
		local after, landed = AttackState.land(current, swing, root ~= nil and SwordService.isReady(player))
		states[player] = after
		if landed and root then
			hit(player, root, attack.damage)
		end
	end)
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

	folder.Parent = ReplicatedStorage
end

-- Calls listener at the start of every accepted attack
function AttackService.onAttack(listener: (Player) -> ())
	table.insert(listeners, listener)
end

-- In a swing that cannot be left yet. A little less, because the next request can arrive early.
function AttackService.isSwinging(player: Player): boolean
	local state = states[player]
	local last = state and state.last
	if not last then
		return false
	end
	local swing = Config.combo.hits[last.step]
	local free = swing.chainAt or swing.recoverAt or swing.duration
	return os.clock() - last.startedAt < free - Config.cooldownSlack
end

function AttackService.start()
	DummyService.start()
	createRemotes()
	DodgeService.onDodge(cancel)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
end

return AttackService
