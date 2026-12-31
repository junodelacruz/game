--!strict
-- Every enemy type in the game. The list is explicit so it loads the same way under Lune and in Studio.
local Types = require("./Types")

local EnemyRegistry = {}

EnemyRegistry.definitions = {
	require("../Config/Enemies/Swordsman"),
} :: { Types.EnemyDefinition }

local byId: { [string]: Types.EnemyDefinition } = {}
for _, definition in EnemyRegistry.definitions do
	byId[definition.id] = definition
end

function EnemyRegistry.get(id: string): Types.EnemyDefinition?
	return byId[id]
end

return EnemyRegistry
