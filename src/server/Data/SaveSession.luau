--!strict
-- Loading and saving one player's record under a session lock, so only one server at a time can write it.
-- The store, clock and waiting are passed in, so this runs against a fake store in tests.

local PlayerRecord = require("./PlayerRecord")

local SaveSession = {}

export type Deps = {
	store: any, -- a GlobalDataStore, or anything with its UpdateAsync
	now: () -> number, -- seconds, comparable between servers
	wait: (number) -> (),
	random: () -> number, -- 0 to 1
	defaults: PlayerRecord.Record,
	migrations: { PlayerRecord.Migration },
	lockTimeout: number,
	loadDelays: { number },
	saveDelays: { number },
}

export type LoadStatus = "ok" | "locked" | "unreadable" | "failed"
export type SaveStatus = "ok" | "lost" | "failed"

-- Runs attempt until it says it is done, waiting between tries. The jitter keeps servers from retrying together.
local function retry(deps: Deps, delays: { number }, attempt: () -> boolean)
	for try = 1, #delays + 1 do
		if attempt() or try > #delays then
			return
		end
		deps.wait(delays[try] * (1 + deps.random() * 0.5))
	end
end

-- Takes the lock and returns the record. Only "ok" gives a record, and only that session may save.
-- The third value is the store's error, for the log.
function SaveSession.load(
	deps: Deps,
	key: string,
	userId: number,
	sessionId: string
): (LoadStatus, PlayerRecord.Record?, string?)
	local status: LoadStatus = "failed"
	local record: PlayerRecord.Record? = nil
	local problem: string? = nil

	retry(deps, deps.loadDelays, function()
		local ok, err = pcall(function()
			deps.store:UpdateAsync(key, function(stored: any)
				-- The store may run this more than once, so every run sets the result again
				record = nil

				if stored ~= nil and type(stored) ~= "table" then
					status = "unreadable"
					return nil
				end

				local lock = stored and stored.session
				if lock and lock.id ~= sessionId and deps.now() - lock.time < deps.lockTimeout then
					status = "locked"
					return nil
				end

				local data = nil
				if stored ~= nil then
					data = stored.data
					if data == nil then
						status = "unreadable"
						return nil
					end
				end

				local read = PlayerRecord.read(data, deps.defaults, deps.migrations)
				if not read then
					status = "unreadable"
					return nil
				end

				status = "ok"
				record = read
				return { data = PlayerRecord.copy(read), session = { id = sessionId, time = deps.now() } }, { userId }
			end)
		end)

		if not ok then
			status = "failed"
			record = nil
			problem = tostring(err)
			return false
		end
		-- An unreadable save will not change by asking again
		return status ~= "locked"
	end)

	return status, record, problem
end

-- Writes the record if this session still holds the lock, and gives the lock up when release is true.
-- "lost" means another server took over or the data was deleted, and nothing was written.
function SaveSession.save(
	deps: Deps,
	key: string,
	userId: number,
	sessionId: string,
	record: PlayerRecord.Record,
	release: boolean
): (SaveStatus, string?)
	local status: SaveStatus = "failed"
	local problem: string? = nil

	retry(deps, deps.saveDelays, function()
		local ok, err = pcall(function()
			deps.store:UpdateAsync(key, function(stored: any)
				local lock = type(stored) == "table" and stored.session
				if not lock or lock.id ~= sessionId then
					status = "lost"
					return nil
				end

				status = "ok"
				local session = if release then nil else { id = sessionId, time = deps.now() }
				-- Copied here, not before, so a late retry writes the newest values
				return { data = PlayerRecord.copy(record), session = session }, { userId }
			end)
		end)

		if not ok then
			status = "failed"
			problem = tostring(err)
		end
		return ok
	end)

	return status, problem
end

return SaveSession
