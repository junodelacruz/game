--!strict
-- The local player's combat mode, for other client code to read. Only the server changes it
-- (CombatModeService), so there is nothing here to set it with.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.CombatMode)
local CombatModeLogic = require(script.Parent.CombatModeLogic)

local CombatModeClient = {}

local player = Players.LocalPlayer

function CombatModeClient.isInCombat(): boolean
	return CombatModeLogic.isInCombat(player:GetAttribute(Config.combatAttribute))
end

-- When combat will end, in Workspace:GetServerTimeNow() time, or nil while not leaving
function CombatModeClient.getLeaveAt(): number?
	local value = player:GetAttribute(Config.leaveAtAttribute)
	return if type(value) == "number" then value else nil
end

-- Calls callback now, then whenever isInCombat() or getLeaveAt() changes
function CombatModeClient.observe(callback: () -> ())
	player:GetAttributeChangedSignal(Config.combatAttribute):Connect(callback)
	player:GetAttributeChangedSignal(Config.leaveAtAttribute):Connect(callback)
	callback()
end

return CombatModeClient
