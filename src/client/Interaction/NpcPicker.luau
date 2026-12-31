--!strict
-- Finds NPCs in the world: which one a ray points at, and where to stand next to it.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Interaction)
local MovementConfig = require(ReplicatedStorage.Shared.Config.Movement)
local NpcRegistry = require(ReplicatedStorage.Shared.Dialogue.NpcRegistry)
local Types = require(ReplicatedStorage.Shared.Dialogue.Types)
local InteractionLogic = require(script.Parent.InteractionLogic)
local WorldQuery = require(script.Parent.Parent.Movement.WorldQuery)

local NpcPicker = {}

-- How many characters and non-collidable parts one click can see through
local MAX_SKIPPED = 50

local warned: { [string]: boolean } = {}

local function findTagged(instance: Instance): Model?
	local model = instance:FindFirstAncestorOfClass("Model")
	while model and not CollectionService:HasTag(model, Config.tag) do
		model = model:FindFirstAncestorOfClass("Model")
	end
	return model
end

local function definitionOf(model: Model): Types.NpcDefinition?
	local id = model:GetAttribute(Config.idAttribute)
	local npc = if type(id) == "string" then NpcRegistry.get(id) else nil
	local key = `{typeof(id)} {id}`
	if not npc and not warned[key] then
		warned[key] = true
		warn(`{model:GetFullName()}: {Config.idAttribute} "{id}" is not a registered NPC, so it cannot be talked to`)
	end
	return npc
end

-- The NPC a ray points at, unless something solid is in front of it.
-- Unlike the ground raycast this also hits non-collidable parts, because arms and legs often are.
function NpcPicker.pick(ray: Ray): (Model?, Types.NpcDefinition?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local own = Players.LocalPlayer.Character
	if own then
		params:AddToFilter(own)
	end

	for _ = 1, MAX_SKIPPED do
		local result = workspace:Raycast(ray.Origin, ray.Direction * MovementConfig.rayLength, params)
		if not result then
			return nil, nil
		end

		local model = findTagged(result.Instance)
		local npc = model and definitionOf(model)
		if model and npc then
			return model, npc
		end

		local character = WorldQuery.findCharacter(result.Instance)
		if not character and result.Instance.CanCollide then
			return nil, nil
		end
		params:AddToFilter(character or result.Instance)
	end
	return nil, nil
end

local function centerOf(model: Model): Vector3
	local frame = model:GetBoundingBox()
	return frame.Position
end

local function canSee(from: Vector3, model: Model, center: Vector3): boolean
	local lift = Vector3.new(0, Config.sightHeight, 0)
	return WorldQuery.raycast(from + lift, center - from, model) == nil
end

-- Close enough to talk, with no wall in between
function NpcPicker.isNear(position: Vector3, model: Model): boolean
	local center = centerOf(model)
	local offset = center - position
	return InteractionLogic.inRange(offset.X, offset.Y, offset.Z, Config) and canSee(position, model, center)
end

-- Every registered NPC in the world, with where it is
function NpcPicker.all(): { { model: Model, npc: Types.NpcDefinition, center: Vector3 } }
	local found = {}
	for _, model in CollectionService:GetTagged(Config.tag) do
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			local npc = definitionOf(model)
			if npc then
				table.insert(found, { model = model, npc = npc, center = centerOf(model) })
			end
		end
	end
	return found
end

-- Ground points next to the NPC that it can be seen from, nearest to the character first
function NpcPicker.standPoints(position: Vector3, model: Model): { Vector3 }
	local center = centerOf(model)
	local points: { Vector3 } = {}
	local around = InteractionLogic.standPoints(
		center.X,
		center.Z,
		position.X,
		position.Z,
		Config.standDistance,
		Config.standPointCount
	)
	for _, point in around do
		local above = Vector3.new(point.x, center.Y, point.z)
		local ground = WorldQuery.raycast(above, Vector3.new(0, -Config.standDrop, 0), model)
		if ground and canSee(above, model, center) then
			table.insert(points, ground.Position)
		end
	end
	return points
end

return NpcPicker
