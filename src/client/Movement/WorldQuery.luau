--!strict
-- Questions about the 3D world: raycasts, the straight-line check and PathfindingService.

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Movement)
local PathLogic = require(script.Parent.PathLogic)

local WorldQuery = {}

-- How many characters one cast can see through
local MAX_CHARACTERS_SKIPPED = 10

-- The model with a Humanoid that contains this instance, if any (player or NPC)
function WorldQuery.findCharacter(instance: Instance): Model?
	local model = instance:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

local function newParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- Pass through things you can walk through, such as trigger zones and decorations
	params.RespectCanCollide = true
	return params
end

-- Repeats a cast until it hits something that is not a character
local function skipCharacters(params: RaycastParams, cast: () -> RaycastResult?): RaycastResult?
	for _ = 1, MAX_CHARACTERS_SKIPPED do
		local result = cast()
		if not result then
			return nil
		end
		local character = WorldQuery.findCharacter(result.Instance)
		if not character then
			return result
		end
		params:AddToFilter(character)
	end
	return nil
end

-- The first solid thing that is not a character. ignore is one more thing to see through.
function WorldQuery.raycast(origin: Vector3, direction: Vector3, ignore: Instance?): RaycastResult?
	local params = newParams()
	if ignore then
		params:AddToFilter(ignore)
	end
	return skipCharacters(params, function()
		return workspace:Raycast(origin, direction, params)
	end)
end

-- The ground at x, z within a step of nearY. Nil means a gap or a long drop.
local function findGround(params: RaycastParams, x: number, z: number, nearY: number): RaycastResult?
	local origin = Vector3.new(x, nearY + Config.maxStep + 0.5, z)
	local down = Vector3.new(0, -(Config.maxStep * 2 + 1), 0)
	return skipCharacters(params, function()
		return workspace:Raycast(origin, down, params)
	end)
end

-- Can the character walk straight from its feet to the target, without jumping or falling?
function WorldQuery.isClearLine(feet: Vector3, target: Vector3): boolean
	local offset = target - feet
	local count = PathLogic.sampleCount(Vector3.new(offset.X, 0, offset.Z).Magnitude, Config.groundSampleSpacing)
	local params = newParams()

	-- The box starts above step height, so it ignores kerbs and hits walls
	local height = Config.agentHeight - Config.maxStep
	local size = Vector3.new(Config.directWidth, height, 0.2)
	local lift = Vector3.new(0, Config.maxStep + height / 2, 0)

	local previous = feet
	for i = 1, count do
		local point = feet:Lerp(target, i / count)

		local ground = findGround(params, point.X, point.Z, previous.Y)
		if not ground or ground.Material == Enum.Material.Water then
			return false
		end
		if not PathLogic.canStep(previous.Y, ground.Position.Y, Config.maxStep) then
			return false
		end

		-- Cast along the ground, so walkable slopes do not count as walls
		local nextGround = ground.Position
		local start = CFrame.lookAt(previous + lift, nextGround + lift)
		local wall = skipCharacters(params, function()
			return workspace:Blockcast(start, size, nextGround - previous, params)
		end)
		if wall then
			return false
		end
		previous = nextGround
	end

	-- The last ground found must be the clicked surface, not a floor under or over it
	return PathLogic.canStep(previous.Y, target.Y, Config.maxStep)
end

-- Yields. Returns nil if there is no path that can be walked all the way.
function WorldQuery.computePath(from: Vector3, feet: Vector3, to: Vector3): (Path?, { PathLogic.Waypoint })
	local path = PathfindingService:CreatePath({
		AgentRadius = Config.agentRadius,
		AgentHeight = Config.agentHeight,
		AgentCanJump = false,
		WaypointSpacing = Config.waypointSpacing,
	})
	local ok, message = pcall(function()
		path:ComputeAsync(from, to)
	end)
	if not ok then
		warn(`Pathfinding failed: {message}`)
		return nil, {}
	end
	if path.Status ~= Enum.PathStatus.Success then
		return nil, {}
	end

	local route: { PathLogic.Waypoint } = {}
	for _, waypoint in path:GetWaypoints() do
		table.insert(route, {
			x = waypoint.Position.X,
			y = waypoint.Position.Y,
			z = waypoint.Position.Z,
		})
	end

	-- Check the ground under the route too, so it can never lead off a ledge
	local params = newParams()
	local walkable = PathLogic.isWalkableRoute({ x = feet.X, y = feet.Y, z = feet.Z }, route, function(x, z, nearY)
		local ground = findGround(params, x, z, nearY)
		return if ground then ground.Position.Y else nil
	end, Config.groundSampleSpacing, Config.maxStep)
	if not walkable then
		return nil, {}
	end
	return path, route
end

return WorldQuery
