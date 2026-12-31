--!strict
-- Takes dodge requests and remembers when each player last rolled. The client moves its own character; the server
-- decides the cooldown and when a roll protects from damage. The rules are in DodgeRules.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Dodge)
local CombatModeConfig = require(ReplicatedStorage.Shared.Config.CombatMode)
local DodgeRules = require(ReplicatedStorage.Shared.Dodge.DodgeRules)

local DodgeService = {}

local startedAt: { [Player]: number } = {}
local listeners: { (Player) -> () } = {}

local function isAlive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- The remote carries nothing, so there is no payload to check
local function onDodge(player: Player)
	local now = os.clock()
	local inCombat = player:GetAttribute(CombatModeConfig.combatAttribute) == true
	if
		not inCombat
		or not isAlive(player)
		or not DodgeRules.canStart(startedAt[player], now, Config.cooldown, Config.cooldownSlack)
	then
		return
	end
	startedAt[player] = now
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

function DodgeService.isInvulnerable(player: Player): boolean
	return DodgeRules.isWithin(startedAt[player], os.clock(), Config.invulnerableTime)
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
