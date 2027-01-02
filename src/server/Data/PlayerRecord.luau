--!strict
-- The shape of a player's saved progress and how old saves are brought up to date. Plain values only.

local PlayerRecord = {}

export type Record = { [string]: any }
export type Migration = (Record) -> Record

-- migrations[n] turns a version n record into version n + 1. Add one here when a field changes meaning or moves.
-- A new field only needs a default in Config.
PlayerRecord.migrations = {} :: { Migration }

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = copy(item)
	end
	return result
end

PlayerRecord.copy = copy

-- The record to play with, from what the store holds (nil for a new player). The input is not changed.
-- Returns nil when the save cannot be understood, and then it must not be written over.
function PlayerRecord.read(stored: any, defaults: Record, migrations: { Migration }): Record?
	local current = #migrations + 1

	if stored == nil then
		local record = copy(defaults)
		record.version = current
		return record
	end

	if type(stored) ~= "table" then
		return nil
	end

	local version = stored.version
	-- A newer version was written by a newer server, whose fields this one could lose
	if type(version) ~= "number" or version % 1 ~= 0 or version < 1 or version > current then
		return nil
	end

	local record = copy(stored)
	for from = version, current - 1 do
		local ok, result = pcall(migrations[from], record)
		if not ok or type(result) ~= "table" then
			return nil
		end
		record = result
	end
	record.version = current

	for key, default in defaults do
		if record[key] == nil then
			record[key] = copy(default)
		elseif type(record[key]) ~= type(default) then
			return nil
		end
	end

	return record
end

return PlayerRecord
