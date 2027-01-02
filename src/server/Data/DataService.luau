--!strict
-- Loads each player's progress on join and saves it on leave, on shutdown and every so often between.
-- The rules live in PlayerRecord and SaveSession.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.PlayerData)
local PlayerRecord = require(script.Parent.PlayerRecord)
local SaveSession = require(script.Parent.SaveSession)

local DataService = {}

type Session = {
	key: string,
	userId: number,
	id: string,
	record: PlayerRecord.Record?, -- nil while loading
	leaving: boolean,
}

-- A session stays here until its last save is done, so shutdown can wait for it
local sessions: { [Player]: Session } = {}
local deps: SaveSession.Deps

local function release(player: Player)
	local session = sessions[player]
	if not session or session.leaving then
		return
	end
	session.leaving = true

	-- Still loading: the load sees the flag and releases when it is done
	local record = session.record
	if not record then
		return
	end

	local status, problem = SaveSession.save(deps, session.key, session.userId, session.id, record, true)
	if status ~= "ok" then
		warn(`[Data] Final save for {session.key} {status}: {problem or "lock not held"}`)
	end
	sessions[player] = nil
end

local function autoSave(player: Player, session: Session)
	local record = session.record
	if sessions[player] ~= session or session.leaving or not record then
		return
	end

	local status, problem = SaveSession.save(deps, session.key, session.userId, session.id, record, false)
	-- They left while this was saving, and the final save takes it from here
	if sessions[player] ~= session or session.leaving then
		return
	end
	if status == "lost" then
		warn(`[Data] {session.key} is no longer ours; this visit will not be saved further`)
		return
	elseif status == "failed" then
		warn(`[Data] Auto save for {session.key} failed: {problem}`)
	end
	task.delay(Config.autoSaveInterval, autoSave, player, session)
end

local function load(player: Player)
	if sessions[player] then
		return
	end
	local session: Session = {
		key = Config.keyPrefix .. player.UserId,
		userId = player.UserId,
		id = HttpService:GenerateGUID(false),
		record = nil,
		leaving = false,
	}
	sessions[player] = session

	local status, record, problem = SaveSession.load(deps, session.key, session.userId, session.id)
	if not record then
		-- They play on without saved progress, and nothing of theirs is written
		warn(`[Data] Could not load {session.key} ({status}): {problem or "no error"}`)
		sessions[player] = nil
		return
	end
	session.record = record

	if session.leaving then
		session.leaving = false
		release(player)
		return
	end

	-- A random first wait spreads the saves of many players and servers out
	task.delay(Config.autoSaveInterval * (0.5 + math.random() * 0.5), autoSave, player, session)
end

-- The player's progress, to read and change on the server. nil while loading, and for good if the load failed,
-- so nothing should be granted or spent then.
function DataService.get(player: Player): PlayerRecord.Record?
	local session = sessions[player]
	return session and session.record
end

function DataService.start()
	local ok, store = pcall(DataStoreService.GetDataStore, DataStoreService, Config.storeName)
	if not ok then
		warn(`[Data] Progress will not be saved: {store}`)
		return
	end

	deps = {
		store = store,
		now = os.time,
		wait = task.wait,
		random = math.random,
		defaults = Config.defaults,
		migrations = PlayerRecord.migrations,
		lockTimeout = Config.lockTimeout,
		loadDelays = Config.loadDelays,
		saveDelays = Config.saveDelays,
	}

	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end

	game:BindToClose(function()
		for player in sessions do
			task.spawn(release, player)
		end
		local deadline = os.clock() + Config.shutdownTimeout
		while next(sessions) and os.clock() < deadline do
			task.wait()
		end
	end)
end

return DataService
