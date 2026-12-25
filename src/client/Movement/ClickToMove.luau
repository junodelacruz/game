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
local WorldQuery = require(script.Parent.WorldQuery)

local ClickToMove = {}

local player = Players.LocalPlayer

local holding = false
-- The humanoid that was told to move, so a respawn cancels the walk
local walker: Humanoid? = nil
local goal: Vector3? = nil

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

-- The ground point under the mouse, or nil for sky and UI
local function pickPoint(): Vector3?
	local camera = workspace.CurrentCamera
	local mouse = UserInputService:GetMouseLocation()
	-- Mouse coordinates include the top bar; GUI coordinates do not
	local onGui = mouse - GuiService:GetGuiInset()
	if not camera or ScreenUI.blocks(onGui.X, onGui.Y) then
		return nil
	end

	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local result = WorldQuery.raycast(ray.Origin, ray.Direction * Config.rayLength)
	return result and result.Position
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

-- Forget the walk without touching the humanoid
local function clear()
	cancel()
	goal = nil
	walker = nil
	Marker.hide()
end

-- Moving to where we already are stops the humanoid
local function halt(humanoid: Humanoid, root: BasePart)
	humanoid:MoveTo(root.Position)
end

local function giveUp(humanoid: Humanoid, root: BasePart)
	cancel()
	halt(humanoid, root)
	if goal then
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
	if waypoint.jump then
		humanoid.Jump = true
	end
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
	local request = latestRequest
	pending = true
	plannedAt = os.clock()

	task.spawn(function()
		local path, newRoute = WorldQuery.computePath(root.Position, target)
		if not PathLogic.isCurrent(request, latestRequest) then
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

local function setDestination(humanoid: Humanoid, root: BasePart, point: Vector3, direct: boolean)
	goal = point
	walker = humanoid
	retries = 0
	Marker.show(point)

	if direct then
		cancel()
		startRoute(humanoid, root, { { x = point.X, y = point.Y, z = point.Z, jump = false } }, 1)
	else
		plan(humanoid, root)
	end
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
		setDestination(humanoid, root, point, direct)
	end
end

local function updateRoute(humanoid: Humanoid, root: BasePart)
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
		clear()
	elseif action == "stalled" or (action == "arrived" and now - current.progressAt >= Config.stallTime) then
		-- The second case is standing under or over a waypoint without reaching it
		retry(humanoid, root)
	end
end

local function update()
	-- The release event can be missed, for example if the window loses focus
	if holding and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		holding = false
	end

	local humanoid, root = getCharacterParts()
	if not humanoid or not root then
		clear()
		return
	end
	if walker and walker ~= humanoid then
		clear()
	end

	if holding then
		-- The default camera locks the cursor on right drag; unlock it so it can steer.
		-- Except during a middle drag, where the camera needs it locked
		if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3) then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		end
		updateHeld(humanoid, root)
	end

	updateRoute(humanoid, root)
end

local function onInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseButton2 then
		return
	end

	local humanoid, root = getCharacterParts()
	local point = pickPoint()
	if humanoid and root and point then
		holding = true
		checkedAt = os.clock()
		-- A new click always drops the current path straight away
		cancel()
		halt(humanoid, root)
		setDestination(humanoid, root, point, WorldQuery.isClearLine(feetPosition(humanoid, root), point))
	end
end

local function onInputEnded(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		holding = false
	end
end

-- On a touchscreen laptop the thumbstick takes over, so drop the clicked destination
local function onLastInputTypeChanged(inputType: Enum.UserInputType)
	if inputType == Enum.UserInputType.Touch then
		holding = false
		clear()
	end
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
