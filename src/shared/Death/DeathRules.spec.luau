--!strict
local DeathRules = require("./DeathRules")
local Config = require("../Config/Death")
local Enemy = require("../Config/Enemies/Swordsman")
local Finisher = require("../Config/Finisher")

return {
	["no clip means the normal death"] = function()
		assert(not DeathRules.plays(""), "played nothing")
		assert(DeathRules.plays("rbxassetid://1"), "ignored a clip")
	end,
	["a clip is held just before it runs out"] = function()
		assert(DeathRules.holdAfter(4, 0, 0.5) == 3.5, "wrong")
		assert(DeathRules.holdAfter(4, 3, 0.5) == 0.5, "wrong part of the way in")
		assert(DeathRules.holdAfter(4, 5, 0.5) == 0, "waits after the end")
	end,
	["a player is not respawned before the death is over"] = function()
		assert(DeathRules.respawnTime(3, 4, 1) == 5, "cut off")
		assert(DeathRules.respawnTime(8, 4, 1) == 8, "shortened")
	end,
	["an enemy lies down before it respawns"] = function()
		assert(Config.length < Enemy.respawnDelay, "gone before the death is over")
		assert(
			Finisher.enemyLength - Finisher.defeatTime < Enemy.respawnDelay,
			"gone before the finisher's fall is over"
		)
	end,
}
