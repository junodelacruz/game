--!strict
local PlayerRecord = require("./PlayerRecord")

local DEFAULTS = { level = 1, upgrades = {}, quests = {} }

-- Two made-up changes of shape: a rename, then a new value
local MIGRATIONS: { PlayerRecord.Migration } = {
	function(record)
		record.level = record.lvl
		record.lvl = nil
		return record
	end,
	function(record)
		record.level += 1
		return record
	end,
}

return {
	["gives a new player their own copy of the defaults"] = function()
		local record = PlayerRecord.read(nil, DEFAULTS, {})
		assert(record and record.version == 1 and record.level == 1, "expected a fresh record")
		record.upgrades.sword = 1
		assert(next(DEFAULTS.upgrades) == nil, "expected the defaults left alone")
	end,
	["keeps saved values and fills in missing fields"] = function()
		local record = PlayerRecord.read({ version = 1, level = 4, extra = "x" }, DEFAULTS, {})
		assert(record and record.level == 4, "expected the saved level")
		assert(type(record.upgrades) == "table" and type(record.quests) == "table", "expected filled fields")
		assert(record.extra == "x", "expected unknown fields kept")
	end,
	["runs migrations in order from the saved version"] = function()
		local stored = { version = 1, lvl = 3 }
		local record = PlayerRecord.read(stored, DEFAULTS, MIGRATIONS)
		assert(record and record.version == 3 and record.level == 4, "expected both steps")
		assert(stored.lvl == 3 and stored.version == 1, "expected the input left alone")

		local later = PlayerRecord.read({ version = 2, level = 3 }, DEFAULTS, MIGRATIONS)
		assert(later and later.level == 4, "expected only the second step")
	end,
	["refuses saves it cannot understand"] = function()
		local bad: { any } = {
			"text",
			5,
			{},
			{ version = "1" },
			{ version = 0 },
			{ version = 1.5 },
			{ version = 2 },
			{ version = 1, level = "ten" },
		}
		for index, stored in bad do
			assert(PlayerRecord.read(stored, DEFAULTS, {}) == nil, `expected case {index} refused`)
		end
	end,
	["refuses a save whose migration fails"] = function()
		local failing: { PlayerRecord.Migration } = {
			function()
				error("broken")
			end,
		}
		assert(PlayerRecord.read({ version = 1 }, DEFAULTS, failing) == nil, "expected nil")
	end,
}
