--!strict
-- Reads the Npcs folder, so unlike the modules it tests this spec only runs under Lune
local fs = require("@lune/fs")

local NpcRegistry = require("./NpcRegistry")
local NpcValidator = require("./NpcValidator")

return {
	["registered NPCs: all valid"] = function()
		local errors = NpcValidator.validate(NpcRegistry.definitions :: { any })
		assert(#errors == 0, table.concat(errors, "\n"))
	end,
	["Config/Npcs: every file is registered under its file name"] = function()
		local files = fs.readDir("src/shared/Config/Npcs")
		for _, file in files do
			local id = string.match(file, "^(.+)%.luau$")
			assert(id, `{file}: only NPC .luau files belong in Config/Npcs`)
			assert(NpcRegistry.get(id), `{file}: add it to NpcRegistry, with id = "{id}"`)
		end
		assert(#files == #NpcRegistry.definitions, "NpcRegistry has an entry without its own file")
	end,
	["get: unknown id returns nil"] = function()
		assert(NpcRegistry.get("Nobody") == nil, "expected nil")
	end,
}
