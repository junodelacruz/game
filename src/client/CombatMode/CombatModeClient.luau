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

-- Calls callback(inCombat) with the current mode at once, then after every change
function CombatModeClient.observe(callback: (inCombat: boolean) -> ()): RBXScriptConnection
	local connection = player:GetAttributeChangedSignal(Config.combatAttribute):Connect(function()
		callback(CombatModeClient.isInCombat())
	end)
	callback(CombatModeClient.isInCombat())
	return connection
end

return CombatModeClient
