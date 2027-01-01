--!strict
-- Walks one enemy to a goal: straight when the way is clear, otherwise along a path. Call goTo again and again; it
-- never waits. When to compute a path is up to PathRules, and following one to Route.

local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config.Enemy)
local LineOfSight = require(script.Parent.Parent.Combat.LineOfSight)
local PathRules = require(script.Parent.PathRules)
local Route = require(script.Parent.Route)

local EnemyMover = {}

type Path = { waypoints: { Route.Waypoint }, index: number, blocked: RBXScriptConnection }

export type Mover = {
	humanoid: Humanoid,
	root: BasePart,
	walking: boolean,
	path: Path?, -- the one being followed
	last: PathRules.LastPath?,
	request: number, -- the latest computation; the result of an older one is dropped
	pending: boolean, -- it is still being computed
}

function EnemyMover.new(humanoid: Humanoid, root: BasePart): Mover
	return { humanoid = humanoid, root = root, walking = false, path = nil, last = nil, request = 0, pending = false }
end

local function clearPath(mover: Mover)
	if mover.path then
		mover.path.blocked:Disconnect()
		mover.path = nil
	end
end

-- Forgets the path, also one still being computed
local function dropPath(mover: Mover)
	clearPath(mover)
	mover.request += 1
	mover.pending = false
end

-- From the root part's middle down to the ground it stands on
local function standingHeight(mover: Mover): number
	return mover.humanoid.HipHeight + mover.root.Size.Y / 2
end

-- Can it walk to the goal in a straight line? No walls in between, and ground to walk on over the next stretch.
local function isDirect(mover: Mover, goal: Vector3): boolean
	local from = mover.root.Position
	local offset = goal - from
	local distance = offset.Magnitude
	if distance < 0.1 then
		return true
	end

	local direct = Config.direct
	local params = RaycastParams.new()
	params.ExcludeInstances = LineOfSight.findFighters()
	params.RespectCanCollide = true
	params.IgnoreWater = true
	-- The block misses a wall that it starts in, such as one the enemy leans against. The ray does not.
	local size = Vector3.new(direct.width, direct.height, 0.1)
	if
		Workspace:Raycast(from, offset, params)
		or Workspace:Blockcast(CFrame.lookAt(from, goal), size, offset, params)
	then
		return false
	end

	local down = Vector3.new(0, -(standingHeight(mover) + direct.maxDrop), 0)
	for _, along in Route.groundChecks(distance, direct.groundAhead, direct.groundSpacing) do
		if not Workspace:Raycast(from + offset.Unit * along, down, params) then
			return false
		end
	end
	return true
end

local function computePath(mover: Mover, goal: Vector3, now: number)
	mover.request += 1
	mover.pending = true
	mover.last = { computedAt = now, x = goal.X, y = goal.Y, z = goal.Z }
	local request = mover.request
	local from = mover.root.Position

	task.spawn(function()
		local path = PathfindingService:CreatePath(Config.path.agent)
		local ok = pcall(path.ComputeAsync, path, from, goal)
		if request ~= mover.request then
			return -- the enemy has moved on to something else
		end
		mover.pending = false
		clearPath(mover)
		if not ok or path.Status ~= Enum.PathStatus.Success then
			return -- PathRules decides when to try again
		end

		local waypoints: { Route.Waypoint } = {}
		for _, waypoint in path:GetWaypoints() do
			local position = waypoint.Position
			table.insert(waypoints, { x = position.X, y = position.Y, z = position.Z })
		end
		local following: Path
		following = {
			waypoints = waypoints,
			index = 2, -- the first one is where it was when it asked
			blocked = path.Blocked:Connect(function(index)
				if mover.path == following and index >= following.index then
					clearPath(mover)
				end
			end),
		}
		mover.path = following
	end)
end

local function walkTo(mover: Mover, position: Vector3)
	mover.walking = true
	mover.humanoid:MoveTo(position)
end

local function halt(mover: Mover)
	if mover.walking then
		mover.walking = false
		mover.humanoid:MoveTo(mover.root.Position)
	end
end

function EnemyMover.goTo(mover: Mover, goal: Vector3, now: number)
	if isDirect(mover, goal) then
		dropPath(mover)
		walkTo(mover, goal)
		return
	end

	local settings = Config.path
	local path = mover.path
	if path then
		local at = mover.root.Position
		local feet = at.Y - standingHeight(mover)
		local index = Route.advance(
			path.waypoints,
			path.index,
			at.X,
			feet,
			at.Z,
			settings.waypointRadius,
			settings.waypointHeight
		)
		if index then
			path.index = index
		else
			clearPath(mover)
		end
	end
	local usable = mover.path ~= nil
	if not mover.pending and PathRules.needsNew(mover.last, usable, goal.X, goal.Y, goal.Z, now, settings) then
		computePath(mover, goal, now)
	end

	path = mover.path -- the computation may have finished at once
	local waypoint = path and path.waypoints[path.index]
	if waypoint then
		walkTo(mover, Vector3.new(waypoint.x, waypoint.y, waypoint.z))
	else
		halt(mover)
	end
end

-- Where it would stand after a short flat offset: the change in height, or nil at a wall or past a ledge
local function riseAfter(mover: Mover, offset: Vector3): number?
	local from = mover.root.Position
	local direct = Config.direct
	local params = RaycastParams.new()
	params.ExcludeInstances = LineOfSight.findFighters()
	params.RespectCanCollide = true
	params.IgnoreWater = true
	local size = Vector3.new(direct.width, direct.height, 0.1)
	-- Half the body's width ahead, so that it stops before it is inside the wall
	local reach = offset + offset.Unit * (direct.width / 2)
	if
		Workspace:Raycast(from, reach, params)
		or Workspace:Blockcast(CFrame.lookAt(from, from + offset), size, offset, params)
	then
		return nil
	end
	local height = standingHeight(mover)
	local ground = Workspace:Raycast(from + offset, Vector3.new(0, -(height + direct.maxDrop), 0), params)
	return if ground then ground.Position.Y + height - (from.Y + offset.Y) else nil
end

-- Moves it by a short flat offset at once, for a lunge. It stays where it is at a wall or past a ledge, and follows
-- the ground up and down.
function EnemyMover.slide(mover: Mover, offset: Vector3)
	if offset.Magnitude < 0.01 then
		return
	end
	local rise = riseAfter(mover, offset)
	if rise then
		mover.root.CFrame += offset + Vector3.new(0, rise, 0)
	end
end

-- Can it move this far at once: no wall in between, and ground halfway and at the end?
function EnemyMover.isClear(mover: Mover, offset: Vector3): boolean
	return riseAfter(mover, offset / 2) ~= nil and riseAfter(mover, offset) ~= nil
end

-- Walks a flat way, at most one long, for circling: a short step ahead, over and over. False, standing still, at a wall
-- or a ledge.
function EnemyMover.step(mover: Mover, way: Vector3, ahead: number): boolean
	dropPath(mover)
	if way.Magnitude < 0.05 then
		halt(mover)
		return true
	end
	if not riseAfter(mover, way.Unit * ahead) then
		halt(mover)
		return false
	end
	walkTo(mover, mover.root.Position + way * ahead)
	return true
end

function EnemyMover.stop(mover: Mover)
	dropPath(mover)
	halt(mover)
end

return EnemyMover
