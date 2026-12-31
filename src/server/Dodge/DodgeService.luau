--!strict
-- Takes dodge requests and remembers when each player last rolled. The client moves its own character; the server
-- decides the cooldown and when a roll protects from damage. The rules are in DodgeRules.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Dodge)
local CombatModeConfig = require(ReplicatedStorage.Shared.Config.CombatMode)
local DodgeRules = require(ReplicatedStorage.Shared.Dodge.DodgeRules)
local Stagger = require(script.Parent.Parent.Guard.Stagger)

local DodgeService = {}

local startedAt: { [Player]: number } = {}
local listeners: { (Player) -> () } = {}

local function isAlive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- claimed is when the client says it pressed, on the server's clock. The roll counts from then, within the cap.
local function onDodge(player: Player, claimed: unknown)
	local age = DodgeRules.pressAge(claimed, Workspace:GetServerTimeNow(), Config.lateWait)
	if not age then
		return
	end
	local pressedAt = os.clock() - age
	local inCombat = player:GetAttribute(CombatModeConfig.combatAttribute) == true
	if
		not inCombat
		or not isAlive(player)
		or Stagger.isStaggered(player)
		or not DodgeRules.canStart(startedAt[player], pressedAt, Config.cooldown, Config.cooldownSlack)
	then
		return
	end
	startedAt[player] = pressedAt
	for _, listener in listeners do
		listener(player)
	end
end

-- Calls listener at the start of every accepted roll
function DodgeService.onDodge(listener: (Player) -> ())
	table.insert(listeners, listener)
end

-- A little less than the roll, because the next request can arrive early
function DodgeService.isRolling(player: Player): boolean
	return DodgeRules.isWithin(startedAt[player], os.clock(), Config.duration - Config.cooldownSlack)
end

-- Seconds since the latest accepted roll began, nil without one
function DodgeService.sinceRoll(player: Player, now: number): number?
	local at = startedAt[player]
	return if at then now - at else nil
end

-- at is when the damage landed, in os.clock time. Ask Config.lateWait after it, so a late press has arrived.
function DodgeService.isInvulnerable(player: Player, at: number): boolean
	return DodgeRules.covers(startedAt[player], at, Config.invulnerableTime)
end

function DodgeService.start()
	local folder = Instance.new("Folder")
	folder.Name = Config.remotes.folder

	local dodge = Instance.new("RemoteEvent")
	dodge.Name = Config.remotes.dodge
	dodge.Parent = folder
	dodge.OnServerEvent:Connect(onDodge)

	folder.Parent = ReplicatedStorage

	Players.PlayerRemoving:Connect(function(player)
		startedAt[player] = nil
	end)
end

return DodgeService
