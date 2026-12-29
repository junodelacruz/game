--!strict
-- Decides who is in combat mode and publishes it on the Player. The rules live in CombatModeState.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.CombatMode)
local AreaMath = require(script.Parent.AreaMath)
local CombatModeState = require(script.Parent.CombatModeState)

local AREA_SOURCE = "area"

local CombatModeService = {}

local states: { [Player]: CombatModeState.State } = {}

-- The living character's root part, or nil for a dead or missing character
local function findRoot(player: Player): BasePart?
	local character = player.Character
	if not character or not character:IsDescendantOf(Workspace) then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root
end

local function findAreas(): { BasePart }
	local areas = {}
	for _, instance in CollectionService:GetTagged(Config.areaTag) do
		if instance:IsA("BasePart") and instance:IsDescendantOf(Workspace) then
			table.insert(areas, instance)
		end
	end
	return areas
end

local function isInside(position: Vector3, areas: { BasePart }): boolean
	for _, area in areas do
		local point = area.CFrame:PointToObjectSpace(position)
		local size = area.Size
		if AreaMath.contains(point.X, point.Y, point.Z, size.X, size.Y, size.Z) then
			return true
		end
	end
	return false
end

local function publish(player: Player, state: CombatModeState.State)
	local previous = states[player]
	states[player] = state
	if not previous or previous.leaveAt ~= state.leaveAt then
		-- The state uses os.clock(), which means nothing on a client, so send it as server time
		local leaveAt = if state.leaveAt then Workspace:GetServerTimeNow() + state.leaveAt - os.clock() else nil
		player:SetAttribute(Config.leaveAtAttribute, leaveAt)
	end
	if player:GetAttribute(Config.combatAttribute) == state.inCombat then
		return
	end
	player:SetAttribute(Config.combatAttribute, state.inCombat)
	if RunService:IsStudio() then
		print(`CombatMode: {player.Name} is in {if state.inCombat then "combat" else "noncombat"}`)
	end
end

local function update(player: Player, state: CombatModeState.State)
	local alive = findRoot(player) ~= nil
	publish(player, CombatModeState.update(state, alive, os.clock(), Config.leaveDelay))
end

-- The one way to change a player's mode. A source is a reason to be in combat, for example a quest:
-- turn it on to enter combat and off when it no longer applies. "area" is taken by this service.
function CombatModeService.setSource(player: Player, source: string, active: boolean)
	local state = states[player]
	if state then
		update(player, CombatModeState.setSource(state, source, active))
	end
end

local function checkPlayers()
	local areas = findAreas()
	for player, state in states do
		local root = findRoot(player)
		local inside = root ~= nil and isInside(root.Position, areas)
		update(player, CombatModeState.setSource(state, AREA_SOURCE, inside))
	end
end

local function onPlayerAdded(player: Player)
	publish(player, CombatModeState.new())
	-- A respawn can fall between two checks, so it is not left to them
	player.CharacterAdded:Connect(function()
		local state = states[player]
		if state then
			publish(player, CombatModeState.reset(state))
		end
	end)
end

function CombatModeService.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	local elapsed = 0
	RunService.Heartbeat:Connect(function(deltaTime)
		elapsed += deltaTime
		if elapsed >= Config.checkInterval then
			elapsed = 0
			checkPlayers()
		end
	end)
end

return CombatModeService
