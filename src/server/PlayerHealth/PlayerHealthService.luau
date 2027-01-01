--!strict
-- Sets players' max health and heals them out of combat, in place of Roblox's own healing.
-- The rules live in HealingRules.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CombatModeConfig = require(ReplicatedStorage.Shared.Config.CombatMode)
local Config = require(ReplicatedStorage.Shared.Config.PlayerHealth)
local DeathConfig = require(ReplicatedStorage.Shared.Config.Death)
local DeathRules = require(ReplicatedStorage.Shared.Death.DeathRules)
local keepJoints = require(ReplicatedStorage.Shared.Death.KeepJoints)
local HealingRules = require(script.Parent.HealingRules)

local PlayerHealthService = {}

local function onCharacterChild(child: Instance)
	if child:IsA("Humanoid") then
		child.MaxHealth = Config.maxHealth
		child.Health = Config.maxHealth
		-- Whole, for the death clip its client plays
		child.BreakJointsOnDeath = not DeathRules.plays(DeathConfig.clip)
		if DeathRules.plays(DeathConfig.clip) then
			child.Died:Connect(function()
				keepJoints(child.Parent :: Model)
			end)
		end
	elseif child:IsA("Script") and HealingRules.isDefaultHealScript(child.Name, child.ClassName) then
		-- Off at once so it never heals. Roblox may still be parenting it, and destroying it then fails, so that waits
		child.Enabled = false
		task.defer(child.Destroy, child)
	end
end

local function onCharacterAdded(character: Model)
	-- Roblox can add the script after this, so keep listening for as long as the character exists
	character.ChildAdded:Connect(onCharacterChild)
	for _, child in character:GetChildren() do
		onCharacterChild(child)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

local function healPlayers(elapsed: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local inCombat = player:GetAttribute(CombatModeConfig.combatAttribute) == true
			local health =
				HealingRules.heal(humanoid.Health, humanoid.MaxHealth, inCombat, elapsed, Config.healPerSecond)
			if health ~= humanoid.Health then
				humanoid.Health = health
			end
		end
	end
end

function PlayerHealthService.start()
	if DeathRules.plays(DeathConfig.clip) then
		Players.RespawnTime = DeathRules.respawnTime(Players.RespawnTime, DeathConfig.length, DeathConfig.linger)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed >= Config.healInterval then
			healPlayers(elapsed)
			elapsed = 0
		end
	end)
end

return PlayerHealthService
