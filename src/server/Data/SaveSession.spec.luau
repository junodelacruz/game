--!strict
local SaveSession = require("./SaveSession")

local KEY = "User_7"

-- A store in memory that can be told to fail its next calls
local function fakeStore()
	local store = { values = {} :: { [string]: any }, userIds = nil :: any, failures = 0, calls = 0 }

	function store.UpdateAsync(_self: any, key: string, transform: (any) -> (any, any))
		store.calls += 1
		if store.failures > 0 then
			store.failures -= 1
			error("store is down")
		end
		local value, userIds = transform(store.values[key])
		if value ~= nil then
			store.values[key] = value
			store.userIds = userIds
		end
	end

	return store
end

local function setup()
	local store = fakeStore()
	local world = { time = 1000, waits = {} :: { number }, onWait = nil :: (() -> ())? }
	local deps: SaveSession.Deps = {
		store = store,
		now = function()
			return world.time
		end,
		wait = function(seconds: number)
			table.insert(world.waits, seconds)
			if world.onWait then
				world.onWait()
			end
		end,
		random = function()
			return 0
		end,
		defaults = { level = 1, upgrades = {}, quests = {} },
		migrations = {},
		lockTimeout = 600,
		loadDelays = { 1, 2 },
		saveDelays = { 1 },
	}
	return deps, store, world
end

local function load(deps: SaveSession.Deps, id: string)
	return SaveSession.load(deps, KEY, 7, id)
end

return {
	["locks a new player's key and tags it with the user ID"] = function()
		local deps, store = setup()
		local status, record = load(deps, "a")
		assert(status == "ok" and record and record.level == 1, "expected defaults")
		assert(store.values[KEY].session.id == "a", "expected our lock")
		assert(store.userIds[1] == 7, "expected the user ID")
	end,
	["saves changes and releases the lock for the next session"] = function()
		local deps, store = setup()
		local _, record = load(deps, "a")
		assert(record, "expected a loaded record")
		record.level = 5
		assert(SaveSession.save(deps, KEY, 7, "a", record, true) == "ok", "expected a save")
		assert(store.values[KEY].session == nil, "expected no lock")

		local status, again = load(deps, "b")
		assert(status == "ok" and again and again.level == 5, "expected the saved level")
	end,
	["keeps the lock and renews it on a save that does not release"] = function()
		local deps, store, world = setup()
		local _, record = load(deps, "a")
		assert(record, "expected a loaded record")
		world.time = 1500
		assert(SaveSession.save(deps, KEY, 7, "a", record, false) == "ok", "expected a save")
		assert(store.values[KEY].session.time == 1500, "expected a renewed lock")
	end,
	["waits for another server's lock and then gives up without writing"] = function()
		local deps, store, world = setup()
		load(deps, "a")
		local status, record = load(deps, "b")
		assert(status == "locked" and record == nil, "expected no record")
		assert(#world.waits == 2, "expected every retry used")
		assert(store.values[KEY].session.id == "a", "expected the other lock untouched")
	end,
	["loads once the other server releases"] = function()
		local deps, _, world = setup()
		local _, first = load(deps, "a")
		assert(first, "expected a loaded record")
		world.onWait = function()
			world.onWait = nil
			first.level = 9
			SaveSession.save(deps, KEY, 7, "a", first, true)
		end
		local status, record = load(deps, "b")
		assert(status == "ok" and record and record.level == 9, "expected the other server's last save")
	end,
	["takes over a lock that expired, and the old server can no longer write"] = function()
		local deps, store, world = setup()
		local _, old = load(deps, "a")
		assert(old, "expected a loaded record")
		world.time += 600
		assert(load(deps, "b") == "ok", "expected a takeover")

		old.level = 99
		assert(SaveSession.save(deps, KEY, 7, "a", old, true) == "lost", "expected the save refused")
		assert(store.values[KEY].data.level == 1, "expected the data untouched")
		assert(store.values[KEY].session.id == "b", "expected the new lock kept")
	end,
	["does not bring back deleted data"] = function()
		local deps, store = setup()
		local _, record = load(deps, "a")
		assert(record, "expected a loaded record")
		store.values[KEY] = nil
		assert(SaveSession.save(deps, KEY, 7, "a", record, true) == "lost", "expected the save refused")
		assert(store.values[KEY] == nil, "expected nothing written")
	end,
	["never writes over data it could not load"] = function()
		local deps, store = setup()
		store.values[KEY] = { data = { version = 1, level = 20 } }
		store.failures = 100
		local status, record, problem = load(deps, "a")
		assert(status == "failed" and record == nil, "expected no record")
		assert(problem and string.find(problem, "store is down"), "expected the store's error")
		assert(store.calls == 3, "expected a limited number of tries")
		assert(store.values[KEY].data.level == 20, "expected the data untouched")
	end,
	["never writes over data it cannot understand"] = function()
		local bad: { any } = { "text", { level = 20 }, { data = { version = 2 } } }
		for index, stored in bad do
			local deps, store = setup()
			store.values[KEY] = stored
			local status, record = load(deps, "a")
			assert(status == "unreadable" and record == nil, `expected case {index} refused`)
			assert(store.values[KEY] == stored and store.calls == 1, `expected case {index} untouched, once`)
		end
	end,
	["retries a failed load and a failed save"] = function()
		local deps, store = setup()
		store.failures = 1
		local status, record = load(deps, "a")
		assert(status == "ok" and record, "expected the second try to load")

		record.level = 2
		store.failures = 1
		assert(SaveSession.save(deps, KEY, 7, "a", record, true) == "ok", "expected the second try to save")
		assert(store.values[KEY].data.level == 2, "expected the new level")
	end,
	["reports a save that never got through"] = function()
		local deps, store = setup()
		local _, record = load(deps, "a")
		assert(record, "expected a loaded record")
		store.failures = 100
		local status, problem = SaveSession.save(deps, KEY, 7, "a", record, true)
		assert(status == "failed" and problem, "expected the failure")
	end,
}
