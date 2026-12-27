--!strict
-- Every NPC in the game. The list is explicit so it loads the same way under Lune and in Studio.
local Types = require("./Types")

local NpcRegistry = {}

NpcRegistry.definitions = {
	require("../Config/Npcs/Guide"),
} :: { Types.NpcDefinition }

local byId: { [string]: Types.NpcDefinition } = {}
for _, definition in NpcRegistry.definitions do
	byId[definition.id] = definition
end

function NpcRegistry.get(id: string): Types.NpcDefinition?
	return byId[id]
end

return NpcRegistry
