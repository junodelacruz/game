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
local GuardMeter = require(ReplicatedStorage.Shared.Guard.GuardMeter)
local AttackService = require(script.Parent.Parent.Attack.AttackService)
local DodgeService = require(script.Parent.Parent.Dodge.DodgeService)
local SwordService = require(script.Parent.Parent.Sword.SwordService)
local Stagger = require(script.Parent.Stagger)

local GuardService = {}

local states: { [Player]: GuardRules.State } = {}
local meters: { [Player]: GuardMeter.State } = {}
local resultRemote: RemoteEvent? = nil
local METER = Config.meter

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

local function meterOf(player: Player): GuardMeter.State
	return meters[player] or GuardMeter.new(os.clock(), METER)
end

-- Makes a new meter the current one, shows it to the player and breaks the guard if it has just run out
local function setMeter(player: Player, meter: GuardMeter.State)
	local previous = meters[player]
	meters[player] = meter
	player:SetAttribute(METER.valueAttribute, math.ceil(meter.value))
	local brokenAt = meter.brokenAt
	if not brokenAt or (previous and previous.brokenAt == brokenAt) then
		return
	end
	local state = states[player]
	if state then
		states[player] = GuardRules.lower(state, brokenAt, 0)
	end
	Stagger.set(player, brokenAt + METER.breakStagger)
	-- The client counts on the server's clock, which is not this one
	player:SetAttribute(METER.brokenAtAttribute, Workspace:GetServerTimeNow() - (os.clock() - brokenAt))
	fire(player, nil, "broken")
end

local function mayRaise(player: Player): boolean
	return player:GetAttribute(CombatModeConfig.combatAttribute) == true
		and isAlive(player)
		and SwordService.isReady(player)
		and not DodgeService.isRolling(player)
		and not AttackService.isSwinging(player)
		and GuardMeter.canGuard(meterOf(player), os.clock(), METER)
end

local function lower(player: Player, at: number, minHold: number)
	local state = states[player]
	if state then
		states[player] = GuardRules.lower(state, at, minHold)
		setMeter(player, GuardMeter.setGuarding(meterOf(player), false, at, METER))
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
		lower(player, at, Config.minHold)
	elseif mayRaise(player) then
		local state = states[player] or GuardRules.new()
		states[player] = GuardRules.raise(state, at, fresh == true, Config.rearmTime)
		AttackService.dropCharge(player)
		setMeter(player, GuardMeter.setGuarding(meterOf(player), true, at, METER))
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

-- Every client draws the flash and plays the sound. damage is what the blow would have done, which the meter pays for
-- a block.
function GuardService.report(defender: Player, attacker: BasePart?, outcome: GuardRules.Outcome, damage: number)
	fire(defender, attacker, outcome)
	local now = os.clock()
	if outcome == "parry" then
		setMeter(defender, GuardMeter.parried(meterOf(defender), now, METER))
	else
		setMeter(defender, GuardMeter.blocked(meterOf(defender), damage, now, METER))
	end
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
		lower(player, os.clock(), 0)
	end
	AttackService.onAttack(cut)
	DodgeService.onDodge(cut)

	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			states[player] = nil
			meters[player] = nil
			Stagger.set(player, nil)
			player:SetAttribute(METER.valueAttribute, METER.max)
			player:SetAttribute(METER.brokenAtAttribute, nil)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
		meters[player] = nil
		Stagger.set(player, nil)
	end)
	RunService.Heartbeat:Connect(function()
		for player, meter in meters do
			setMeter(player, GuardMeter.advance(meter, os.clock(), METER))
		end
	end)
end

return GuardService
