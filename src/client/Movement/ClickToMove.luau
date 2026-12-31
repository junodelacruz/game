--!strict
-- Roblox layer for right-click-to-move: input, walking the route and cancelling it.
-- The decisions live in MoveLogic and PathLogic.
--
-- A route is a list of waypoints. A clear straight line is a route with one waypoint;
-- anything else comes from PathfindingService.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Movement)
local Marker = require(script.Parent.Marker)
local MoveLogic = require(script.Parent.MoveLogic)
local PathLogic = require(script.Parent.PathLogic)
local ScreenUI = require(script.Parent.Parent.UI.ScreenUI)
local SurfaceLogic = require(script.Parent.SurfaceLogic)
local WorldQuery = require(script.Parent.WorldQuery)

local ClickToMove = {}

export type MoveResult = "arrived" | "failed" | "cancelled"

-- A walk another system asked for through moveTo
type Request = {
	hasArrived: () -> boolean,
	onDone: (MoveResult) -> (),
}

local groundMoveEvent = Instance.new("BindableEvent")

-- Fires when a click starts a walk to the ground, not for moveTo
ClickToMove.groundMoveStarted = groundMoveEvent.Event

local player = Players.LocalPlayer

local holding = false
local clickEnabled = true
-- Right click is down but does not steer: another system claimed the click, or clicking is off
local ignoredPress = false
local clickClaim: ((Ray) -> boolean)? = nil
local request: Request? = nil
-- The humanoid that was told to move, so a respawn cancels the walk
local walker: Humanoid? = nil
local goal: Vector3? = nil
-- A clicked walk counts as arrived arriveRadius short, and the Humanoid covers the rest; the point is kept for a while
local arrived: { point: Vector3, at: number }? = nil
local ARRIVAL_TIME = 1 -- seconds

local route: { PathLogic.Waypoint }? = nil
local index = 1
local move: MoveLogic.Move? = nil -- progress toward route[index]
local blockedConnection: RBXScriptConnection? = nil

local latestRequest = 0
local pending = false -- a path is being computed
local retries = 0
local checkedAt = 0 -- last time a held destination was considered
local plannedAt = 0 -- last time a path was requested

local function getCharacterParts(): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not humanoid or humanoid.Health <= 0 or not root then
		return nil, nil
	end
	return humanoid, root
end

local function feetPosition(humanoid: Humanoid, root: BasePart): Vector3
	-- R6 has no HipHeight; its legs are 2 studs
	local legs = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight
	return root.Position - Vector3.new(0, root.Size.Y / 2 + legs, 0)
end

-- The ray under the mouse, or nil over UI
function ClickToMove.pickRay(): Ray?
	local camera = workspace.CurrentCamera
	local mouse = UserInputService:GetMouseLocation()
	-- Mouse coordinates include the top bar; GUI coordinates do not
	local onGui = mouse - GuiService:GetGuiInset()
	if not camera or ScreenUI.blocks(onGui.X, onGui.Y) then
		return nil
	end

	return camera:ViewportPointToRay(mouse.X, mouse.Y)
end

-- The ground point under the mouse, or nil for sky, walls and UI
local function pickPoint(): Vector3?
	local ray = ClickToMove.pickRay()
	if not ray then
		return nil
	end
	local result = WorldQuery.raycast(ray.Origin, ray.Direction * Config.rayLength)
	if not result or not SurfaceLogic.isWalkable(result.Normal.Y, Config.maxSlope) then
		return nil
	end
	return result.Position
end

local function stopRoute()
	if blockedConnection then
		blockedConnection:Disconnect()
		blockedConnection = nil
	end
	route = nil
	move = nil
end

-- Drop the route and ignore any path still being computed
local function cancel()
	latestRequest += 1
	pending = false
	stopRoute()
end

-- Forget the walk without touching the humanoid, and tell whoever asked for it how it ended.
-- The callback runs last because it may start another walk.
local function finish(result: MoveResult)
	cancel()
	arrived = if result == "arrived" and goal and not request then { point = goal, at = os.clock() } else nil
	goal = nil
	walker = nil
	local finished = request
	request = nil
	if finished then
		finished.onDone(result)
	end
end

local function clear()
	finish("cancelled")
end

-- Moving to where we already are stops the humanoid
local function halt(humanoid: Humanoid, root: BasePart)
	humanoid:MoveTo(root.Position)
end

local function giveUp(humanoid: Humanoid, root: BasePart)
	cancel()
	halt(humanoid, root)
	if request then
		finish("failed")
	elseif goal then
		Marker.showFailed(goal)
	end
end

local function walkToWaypoint(humanoid: Humanoid, root: BasePart)
	local waypoint = route and route[index]
	if not waypoint then
		return
	end
	local distance = MoveLogic.distance(root.Position.X, root.Position.Z, waypoint.x, waypoint.z)
	move = MoveLogic.start(waypoint.x, waypoint.z, distance, os.clock())
	humanoid:MoveTo(Vector3.new(waypoint.x, waypoint.y, waypoint.z))
end

local function startRoute(humanoid: Humanoid, root: BasePart, newRoute: { PathLogic.Waypoint }, first: number)
	stopRoute()
	route = newRoute
	local feet = feetPosition(humanoid, root)
	index = PathLogic.advance(newRoute, first, feet.X, feet.Y, feet.Z, Config)
	walkToWaypoint(humanoid, root)
end

local retry -- defined below; planning and retrying call each other

-- Ask PathfindingService for a route to the goal. The current route is walked until it answers.
local function plan(humanoid: Humanoid, root: BasePart)
	local target = goal
	if not target then
		return
	end

	latestRequest += 1
	local pathRequest = latestRequest
	pending = true
	plannedAt = os.clock()

	task.spawn(function()
		local path, newRoute = WorldQuery.computePath(root.Position, feetPosition(humanoid, root), target)
		if not PathLogic.isCurrent(pathRequest, latestRequest) then
			return
		end
		pending = false

		-- The character may have died while the path was computing
		if getCharacterParts() ~= humanoid then
			clear()
			return
		end
		if not path or #newRoute == 0 then
			giveUp(humanoid, root)
			return
		end

		-- The first waypoint is where the path started, so head for the second
		startRoute(humanoid, root, newRoute, math.min(2, #newRoute))
		blockedConnection = path.Blocked:Connect(function(blockedIndex)
			if PathLogic.blocksRoute(blockedIndex, index) then
				retry(humanoid, root)
			end
		end)
	end)
end

-- The route did not work (blocked or stuck), so look for another one, a limited number of times
function retry(humanoid: Humanoid, root: BasePart)
	if not PathLogic.canRetry(retries, Config.maxRetries) then
		giveUp(humanoid, root)
		return
	end
	retries += 1
	cancel()
	halt(humanoid, root)
	plan(humanoid, root)
end

local function walkTo(humanoid: Humanoid, root: BasePart, point: Vector3, direct: boolean)
	goal = point
	arrived = nil
	walker = humanoid
	retries = 0

	if direct then
		cancel()
		startRoute(humanoid, root, { { x = point.X, y = point.Y, z = point.Z } }, 1)
	else
		plan(humanoid, root)
	end
end

local function setDestination(humanoid: Humanoid, root: BasePart, point: Vector3, direct: boolean, newClick: boolean)
	Marker.show(point, newClick)
	walkTo(humanoid, root, point, direct)
end

local function updateHeld(humanoid: Humanoid, root: BasePart)
	local point = pickPoint()
	if not point then
		return
	end

	local now = os.clock()
	local distance = MoveLogic.distance(root.Position.X, root.Position.Z, point.X, point.Z)
	local last = goal
	local worth = PathLogic.worthRetargeting(
		last and last.X,
		last and last.Z,
		point.X,
		point.Z,
		distance,
		now - checkedAt,
		Config
	)
	if not worth then
		return
	end
	checkedAt = now

	local direct = WorldQuery.isClearLine(feetPosition(humanoid, root), point)
	if direct or PathLogic.mayPlanWhileHeld(pending, now - plannedAt, Config) then
		setDestination(humanoid, root, point, direct, false)
	end
end

local function updateRoute(humanoid: Humanoid, root: BasePart)
	if request and request.hasArrived() then
		halt(humanoid, root)
		finish("arrived")
		return
	end

	local currentRoute = route
	if not currentRoute then
		return
	end

	local feet = feetPosition(humanoid, root)
	local nextIndex = PathLogic.advance(currentRoute, index, feet.X, feet.Y, feet.Z, Config)
	if nextIndex ~= index then
		index = nextIndex
		walkToWaypoint(humanoid, root)
	end

	local current = move
	local waypoint = currentRoute[index]
	if not current or not waypoint then
		return
	end

	local last = index == #currentRoute
	local now = os.clock()
	local distance = MoveLogic.distance(root.Position.X, root.Position.Z, current.x, current.z)
	-- Holding only excuses a lack of progress at the destination, not partway along a path
	local action = MoveLogic.step(current, distance, now, holding and last, Config)

	if action == "refresh" then
		humanoid:MoveTo(Vector3.new(waypoint.x, waypoint.y, waypoint.z))
	elseif pending then
		return -- a new route is coming, so do not end or retry the old one
	elseif action == "arrived" and last then
		-- A request that got here is not satisfied, or the check above would have ended it
		finish(if request then "failed" else "arrived")
	elseif action == "stalled" or (action == "arrived" and now - current.progressAt >= Config.stallTime) then
		-- The second case is standing under or over a waypoint without reaching it
		retry(humanoid, root)
	end
end

local function update()
	-- The release event can be missed, for example if the window loses focus
	if (holding or ignoredPress) and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		holding = false
		ignoredPress = false
	end

	local humanoid, root = getCharacterParts()
	if not humanoid or not root then
		clear()
		return
	end
	if walker and walker ~= humanoid then
		clear()
	end

	if holding or ignoredPress then
		-- The default camera locks the cursor on right drag; unlock it so it can steer.
		-- Except during a middle drag, where the camera needs it locked
		if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3) then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
	end
	if holding then
		updateHeld(humanoid, root)
	end

	updateRoute(humanoid, root)
end

local function onInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseButton2 then
		return
	end

	if not clickEnabled then
		ignoredPress = true
		return
	end

	local humanoid, root = getCharacterParts()
	if not humanoid or not root then
		return
	end
	local ray = ClickToMove.pickRay()
	if ray and clickClaim and clickClaim(ray) then
		ignoredPress = true
		return
	end

	local point = pickPoint()
	if point then
		holding = true
		checkedAt = os.clock()
		-- A new click always drops the current path straight away
		clear()
		halt(humanoid, root)
		groundMoveEvent:Fire()
		setDestination(humanoid, root, point, WorldQuery.isClearLine(feetPosition(humanoid, root), point), true)
	end
end

local function onInputEnded(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		holding = false
		ignoredPress = false
	end
end

-- On a touchscreen laptop the thumbstick takes over, so drop the clicked destination.
-- Walks from moveTo can be started by touch, so whoever asked for them decides when to cancel.
local function onLastInputTypeChanged(inputType: Enum.UserInputType)
	if inputType == Enum.UserInputType.Touch then
		holding = false
		if not request then
			clear()
		end
	end
end

-- How many studs of walking are left, or nil with no walk. The second value is true while there is nothing to brake
-- for: right click is held and may move the destination, or a moveTo, which its caller can end anywhere.
function ClickToMove.getWalk(): (number?, boolean)
	local _, root = getCharacterParts()
	if not root then
		return nil, false
	end
	local position = root.Position
	local target = goal
	if target then
		local remaining = if route
			then PathLogic.remaining(route, index, position.X, position.Z)
			else MoveLogic.distance(position.X, position.Z, target.X, target.Z)
		return remaining, holding or request ~= nil
	end
	local last = arrived
	if last and os.clock() - last.at < ARRIVAL_TIME then
		return MoveLogic.distance(position.X, position.Z, last.point.X, last.point.Z), holding
	end
	return nil, false
end

-- Walk to a point without a marker. hasArrived is checked every frame and can end the walk early;
-- reaching the point while it is still false counts as failed. onDone is called exactly once.
function ClickToMove.moveTo(point: Vector3, hasArrived: () -> boolean, onDone: (MoveResult) -> ())
	holding = false
	clear()
	local humanoid, root = getCharacterParts()
	if not humanoid or not root then
		onDone("failed")
		return
	end
	halt(humanoid, root)
	request = { hasArrived = hasArrived, onDone = onDone }
	walkTo(humanoid, root, point, WorldQuery.isClearLine(feetPosition(humanoid, root), point))
end

-- Stop whatever walk is going on
function ClickToMove.cancel()
	holding = false
	local humanoid, root = getCharacterParts()
	if humanoid and root and walker then
		halt(humanoid, root)
	end
	clear()
end

-- Turns right-click movement on or off. moveTo works either way.
function ClickToMove.setClickEnabled(enabled: boolean)
	clickEnabled = enabled
	if not enabled then
		ClickToMove.cancel()
	end
end

-- The function gets every right click on the world first. Returning true keeps it from moving the character.
function ClickToMove.setClickClaim(claim: (Ray) -> boolean)
	clickClaim = claim
end

function ClickToMove.start()
	UserInputService.InputBegan:Connect(onInputBegan)
	UserInputService.InputEnded:Connect(onInputEnded)
	UserInputService.LastInputTypeChanged:Connect(onLastInputTypeChanged)
	-- Disconnects the path events and discards pending results before the next character
	player.CharacterRemoving:Connect(clear)
	-- After the camera, so the raycast uses this frame's view
	RunService:BindToRenderStep("ClickToMove", Enum.RenderPriority.Camera.Value + 2, update)
end

return ClickToMove
