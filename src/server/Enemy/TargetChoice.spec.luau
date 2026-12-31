--!strict
local TargetChoice = require("./TargetChoice")

local NEAR = { id = 1, dx = 0, dy = 0, dz = -5 }
local MIDDLE = { id = 2, dx = 10, dy = 0, dz = 0 }
local FAR = { id = 3, dx = 0, dy = 0, dz = 20 }
local ALL = { FAR, NEAR, MIDDLE }

local function everyone(): boolean
	return true
end

local function nobody(): boolean
	return false
end

return {
	["takes the nearest noticed player"] = function()
		assert(TargetChoice.choose(nil, ALL, everyone) == NEAR, "expected the nearest")
		local chosen = TargetChoice.choose(nil, ALL, function(player)
			return player ~= NEAR
		end)
		assert(chosen == MIDDLE, "expected the nearest of the noticed ones")
	end,
	["takes nobody when nobody is noticed or there"] = function()
		assert(TargetChoice.choose(nil, ALL, nobody) == nil, "nobody noticed")
		assert(TargetChoice.choose(nil, {}, everyone) == nil, "nobody there")
	end,
	["keeps its target out of sight and with others nearer"] = function()
		assert(TargetChoice.choose(3, ALL, nobody) == FAR, "out of sight")
		assert(TargetChoice.choose(3, ALL, everyone) == FAR, "others nearer")
	end,
	["a target that died or left makes way for the nearest noticed player"] = function()
		assert(TargetChoice.choose(3, { MIDDLE, NEAR }, everyone) == NEAR, "expected the nearest")
		assert(TargetChoice.choose(3, { MIDDLE, NEAR }, nobody) == nil, "expected nobody")
	end,
	["asks about as few players as possible"] = function()
		local asked: { number } = {}
		TargetChoice.choose(nil, ALL, function(player)
			table.insert(asked, player.id)
			return player == MIDDLE
		end)
		assert(table.concat(asked, " ") == "1 2", `asked about {table.concat(asked, " ")}`)
	end,
	["leaves the caller's list alone"] = function()
		local players = { FAR, NEAR }
		TargetChoice.choose(nil, players, everyone)
		assert(players[1] == FAR and players[2] == NEAR, "the list was sorted")
	end,
}
