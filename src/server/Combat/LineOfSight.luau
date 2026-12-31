--!strict
-- Is there a wall between two points? For every attack, whoever makes it. The rules live in LineRules.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.LineOfSight)
local DamageableConfig = require(ReplicatedStorage.Shared.Config.Damageable)
local LineRules = require(script.Parent.LineRules)

local LineOfSight = {}

-- Everyone who can fight: one swing hits several targets, so they never shield each other. Enemies also look past
-- them for a way to walk.
function LineOfSight.findFighters(): { Instance }
	local fighters: { Instance } = CollectionService:GetTagged(DamageableConfig.tag)
	for _, tag in Config.passableTags do
		for _, tagged in CollectionService:GetTagged(tag) do
			table.insert(fighters, tagged)
		end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(fighters, player.Character)
		end
	end
	return fighters
end

-- True if no solid, visible part or terrain is on the straight line between two world positions
function LineOfSight.isClear(from: Vector3, to: Vector3): boolean
	local fighters = LineOfSight.findFighters()
	local params = RaycastParams.new()
	params.RespectCanCollide = true -- pass through what characters can walk through, such as combat areas
	params.IgnoreWater = true

	return LineRules.isClear(function(backward: boolean, ignored: { Instance }): LineRules.Hit<Instance>?
		local excluded = table.clone(fighters)
		table.move(ignored, 1, #ignored, #excluded + 1, excluded)
		params.ExcludeInstances = excluded

		local origin, goal = from, to
		if backward then
			origin, goal = to, from
		end
		local result = Workspace:Raycast(origin, goal - origin, params)
		if not result then
			return nil
		end
		local part = result.Instance :: BasePart
		return { part = part, transparency = part.Transparency }
	end, Config)
end

return LineOfSight
