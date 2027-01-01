--!strict
-- Takes guard requests, remembers when each player's guard was up, and says what it does to a hit. The client only
-- says when it pressed and released the key; the rules are in GuardRules. See docs/systems/guard.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Guard)
local CombatModeConfig = require(ReplicatedStorage.Shared.Config.CombatMode)
local DodgeConfig = require(ReplicatedStorage.Shared.Config.Dodge)
local DodgeRules = require(ReplicatedStorage.Shared.Dodge.DodgeRules)
local GuardRules = require(ReplicatedStorage.Shared.Guard.GuardRules)
local StunConfig = require(ReplicatedStorage.Shared.Config.Stun)
local StaggerMeter = require(script.Parent.Parent.Combat.StaggerMeter)
local StunRules = require(script.Parent.Parent.Combat.StunRules)
local AttackService = require(script.Parent.Parent.Attack.AttackService)
local DodgeService = require(script.Parent.Parent.Dodge.DodgeService)
local SwordService = require(script.Parent.Parent.Sword.SwordService)
local GuardQueue = require(script.Parent.GuardQueue)
local Stagger = require(script.Parent.Stagger)
local Finishing = require(script.Parent.Parent.Finisher.Finishing)

local GuardService = {}

local states: { [Player]: GuardRules.State } = {}
local meters: { [Player]: StaggerMeter.State } = {}
local waiting: { [Player]: GuardQueue.Waiting } = {} -- raises that wait for a swing to be free
local resultRemote: RemoteEvent? = nil
local METER = Config.stagger

local function isAlive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function fire(defender: Player, attacker: BasePart?, outcome: string)
	local character = defender.Character
	if resultRemote and character then
		resultRemote:FireAllClients(character, attacker, outcome)
	end
end

local function meterOf(player: Player): StaggerMeter.State
	return meters[player] or StaggerMeter.new(os.clock())
end

-- Makes a new meter the current one and shows it to the player
local function setMeter(player: Player, meter: StaggerMeter.State)
	meters[player] = meter
	player:SetAttribute(METER.valueAttribute, math.floor(meter.value))
end

local function isImmune(player: Player, now: number): boolean
	return StunRules.isImmune(Stagger.endsAt(player), now, StunConfig.immunity)
end

-- A blocked blow has filled the meter: the guard breaks
local function breakGuard(player: Player, brokenAt: number)
	local state = states[player]
	if state then
		states[player] = GuardRules.lower(state, brokenAt, 0)
	end
	Stagger.set(player, StunRules.earned(Stagger.endsAt(player), brokenAt, METER.stunTime))
	waiting[player] = nil
	AttackService.stagger(player)
	-- The client counts on the server's clock, which is not this one
	player:SetAttribute(METER.brokenAtAttribute, Workspace:GetServerTimeNow() - (os.clock() - brokenAt))
	fire(player, nil, "broken")
	fire(player, nil, StunConfig.outcome)
end

local function mayRaise(player: Player): boolean
	return not Stagger.isStaggered(player)
		and not Finishing.isActive(player, os.clock())
		and player:GetAttribute(CombatModeConfig.combatAttribute) == true
		and isAlive(player)
		and SwordService.isReady(player)
		and not DodgeService.isRolling(player)
		and StaggerMeter.canGuard(meterOf(player), os.clock(), METER.breakCooldown)
end

local function lower(player: Player, at: number, minHold: number)
	local state = states[player]
	if state then
		states[player] = GuardRules.lower(state, at, minHold)
	end
end

local function raise(player: Player, at: number, fresh: boolean, pressed: number?)
	local state = states[player] or GuardRules.new()
	states[player] = GuardRules.raise(state, at, fresh, Config.rearmTime, pressed)
	AttackService.dropCharge(player)
end

-- A raise that waits, once the swing is free. The key is still down: letting go forgets it.
local function raiseWaiting()
	local now = os.clock()
	for player, press in waiting do
		local freeAt = AttackService.swingFreeAt(player)
		local verdict = GuardQueue.decide(mayRaise(player), freeAt, now)
		if verdict ~= "wait" then
			waiting[player] = nil
		end
		if verdict == "raise" then
			raise(player, GuardQueue.from(press.pressed, freeAt), press.fresh, press.pressed)
		end
	end
end

-- claimed is when the client says it pressed or released, on the server's clock. It counts from then, within the same
-- cap as a dodge, because hits wait that long to be judged.
local function onGuard(player: Player, raised: unknown, claimed: unknown, fresh: unknown)
	local age = DodgeRules.pressAge(claimed, Workspace:GetServerTimeNow(), DodgeConfig.lateWait)
	if not age or type(raised) ~= "boolean" then
		return
	end
	local at = os.clock() - age
	if not raised then
		waiting[player] = nil
		lower(player, at, Config.minHold)
		return
	end
	local verdict = GuardQueue.decide(mayRaise(player), AttackService.swingFreeAt(player), os.clock())
	waiting[player] = if verdict == "wait" then { pressed = at, fresh = fresh == true } else nil
	if verdict == "raise" then
		raise(player, at, fresh == true)
	end
end

-- What the guard does to a hit that landed at (os.clock time), from toX, toZ away, on a player then facing lookX,
-- lookZ. Ask Config.Dodge.lateWait after it, so a late press has arrived, and again until Config.parryLate after that
-- while the answer is nil. Nil if it goes through.
function GuardService.judge(
	player: Player,
	at: number,
	lookX: number,
	lookZ: number,
	toX: number,
	toZ: number
): GuardRules.Outcome?
	local state = states[player]
	if not state or not SwordService.isReady(player) then
		return nil
	end
	if not GuardRules.covers(lookX, lookZ, toX, toZ, Config.halfAngle) then
		return nil
	end
	return GuardRules.judge(state, at, Config.parryWindow, Config.parryLate)
end

-- Seconds the player's guard has been up, nil while it is down
function GuardService.heldFor(player: Player, now: number): number?
	local state = states[player]
	local span = state and state.spans[#state.spans]
	return if span and not span.to then now - span.from else nil
end

-- Nothing under way lands, and the guard comes down, until untilTime
local function stun(player: Player, now: number, untilTime: number, attribute: string)
	lower(player, now, 0)
	waiting[player] = nil
	Stagger.set(player, untilTime)
	AttackService.stagger(player)
	player:SetAttribute(attribute, Workspace:GetServerTimeNow())
	fire(player, nil, StunConfig.outcome)
end

-- A heavy blow has got through. False if it does not stun, during a stun or just after one.
function GuardService.stunByHit(player: Player): boolean
	local now = os.clock()
	local untilTime = StunRules.heavy(Stagger.endsAt(player), now, StunConfig.heavyHit, StunConfig.immunity)
	if not untilTime then
		return false
	end
	stun(player, now, untilTime, StunConfig.attribute)
	return true
end

-- An enemy has parried the player: their blow is lost, they cannot attack for a moment and their meter fills. Not a
-- stun unless that filled it: they can still move, roll and guard. True if that stunned them.
function GuardService.parriedByEnemy(player: Player): boolean
	local now = os.clock()
	local meter, full = StaggerMeter.fill(meterOf(player), METER.parriedFill, now, isImmune(player, now), METER)
	setMeter(player, meter)
	Stagger.setRecovery(player, now + Config.enemyParry.recovery)
	AttackService.stagger(player)
	player:SetAttribute(Config.enemyParry.attribute, Workspace:GetServerTimeNow())
	if full then
		stun(player, now, StunRules.earned(Stagger.endsAt(player), now, METER.stunTime), StunConfig.attribute)
	end
	return full
end

-- Every client draws the flash and plays the sound of a blow met by the guard of a character, player or enemy
function GuardService.show(defender: Model, attacker: BasePart?, outcome: string)
	if resultRemote then
		resultRemote:FireAllClients(defender, attacker, outcome)
	end
end

-- A blow of damage has got through: it fills the meter. True if that stunned them.
function GuardService.hit(player: Player, damage: number): boolean
	local now = os.clock()
	local meter, full = StaggerMeter.hit(meterOf(player), damage, now, isImmune(player, now), METER)
	setMeter(player, meter)
	if full then
		stun(player, now, StunRules.earned(Stagger.endsAt(player), now, METER.stunTime), StunConfig.attribute)
	end
	return full
end

-- Every client draws the flash and plays the sound. damage is what the blow would have done, which fills the meter for
-- a block. breaks is a blow that no held guard survives: blocked, it breaks the guard, also within immunity. True if the
-- guard broke.
function GuardService.report(
	defender: Player,
	attacker: BasePart?,
	outcome: GuardRules.Outcome,
	damage: number,
	breaks: boolean?
): boolean
	fire(defender, attacker, outcome)
	local now = os.clock()
	local meter = meterOf(defender)
	local full = false
	if outcome == "parry" then
		meter = StaggerMeter.parried(meter, now, METER)
	elseif breaks then
		meter, full = StaggerMeter.broken(meter, now, METER), true
	else
		meter, full = StaggerMeter.blocked(meter, damage, now, isImmune(defender, now), METER)
	end
	setMeter(defender, meter)
	if full then
		breakGuard(defender, meter.brokenAt :: number)
	end
	return full
end

local function createRemotes()
	local folder = Instance.new("Folder")
	folder.Name = Config.remotes.folder

	local guard = Instance.new("RemoteEvent")
	guard.Name = Config.remotes.guard
	guard.Parent = folder
	guard.OnServerEvent:Connect(onGuard)

	local result = Instance.new("RemoteEvent")
	result.Name = Config.remotes.result
	result.Parent = folder
	resultRemote = result

	folder.Parent = ReplicatedStorage
end

function GuardService.start()
	createRemotes()
	-- A swing or a roll takes the guard down, whatever the client says
	local function cut(player: Player)
		waiting[player] = nil
		lower(player, os.clock(), 0)
	end
	AttackService.onAttack(cut)
	DodgeService.onDodge(cut)

	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			states[player] = nil
			meters[player] = nil
			waiting[player] = nil
			Stagger.set(player, nil)
			player:SetAttribute(METER.valueAttribute, 0)
			player:SetAttribute(METER.brokenAtAttribute, nil)
			player:SetAttribute(Config.enemyParry.attribute, nil)
			player:SetAttribute(StunConfig.attribute, nil)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
		meters[player] = nil
		waiting[player] = nil
		Stagger.set(player, nil)
	end)
	RunService.Heartbeat:Connect(function()
		raiseWaiting()
		for player, meter in meters do
			setMeter(player, StaggerMeter.advance(meter, os.clock(), METER))
		end
	end)
end

return GuardService
