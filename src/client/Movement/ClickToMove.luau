--!strict
-- Roblox layer for right-click-to-move: input, raycast, MoveTo and the marker.
-- The decisions live in MoveLogic.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Movement)
local MoveLogic = require(script.Parent.MoveLogic)

local ClickToMove = {}

-- How many characters one click can see through
local MAX_CHARACTERS_SKIPPED = 10

local player = Players.LocalPlayer

local holding = false
local move: MoveLogic.Move? = nil
local destination = Vector3.zero
-- The humanoid that was told to move, so a respawn cancels the walk
local walker: Humanoid? = nil
local marker: Part? = nil

local function getCharacterParts(): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not humanoid or humanoid.Health <= 0 or not root then
		return nil, nil
	end
	return humanoid, root
end

local function isOverUI(mouse: Vector2): boolean
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end

	-- GUI coordinates start below the top bar; mouse coordinates do not
	local position = mouse - GuiService:GetGuiInset()
	for _, object in playerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
		local content = 1
		if (object:IsA("ImageLabel") or object:IsA("ImageButton")) and object.Image ~= "" then
			content = object.ImageTransparency
		elseif (object:IsA("TextLabel") or object:IsA("TextButton")) and object.Text ~= "" then
			content = object.TextTransparency
		end
		local interactive = object:IsA("GuiButton") or object.Active
		if MoveLogic.blocksClick(interactive, object.BackgroundTransparency, content) then
			return true
		end
	end
	return false
end

-- The model with a Humanoid that contains this instance, if any (player or NPC)
local function findCharacter(instance: Instance): Model?
	local model = instance:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then
			return model
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- The ground point under the mouse, or nil for sky and UI
local function pickPoint(): Vector3?
	local camera = workspace.CurrentCamera
	local mouse = UserInputService:GetMouseLocation()
	if not camera or isOverUI(mouse) then
		return nil
	end

	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- Click through things you can walk through, such as trigger zones and decorations
	params.RespectCanCollide = true

	for _ = 1, MAX_CHARACTERS_SKIPPED do
		local result = workspace:Raycast(ray.Origin, ray.Direction * Config.rayLength, params)
		if not result then
			return nil
		end
		local character = findCharacter(result.Instance)
		if not character then
			return result.Position
		end
		params:AddToFilter(character)
	end
	return nil
end

local function createMarker(): Part
	local part = Instance.new("Part")
	part.Name = "MoveMarker"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.2, Config.markerSize, Config.markerSize)
	part.Color = Color3.fromRGB(Config.markerColor[1], Config.markerColor[2], Config.markerColor[3])
	part.Material = Enum.Material.Neon
	part.Transparency = 0.3
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false -- so clicks and other raycasts pass through it
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function showMarker(position: Vector3)
	local part = marker or createMarker()
	marker = part
	-- A cylinder's round faces point along X, so turn it to lie flat
	part.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	part.Parent = workspace
end

-- Forget the walk without touching the humanoid
local function clear()
	move = nil
	walker = nil
	if marker then
		marker.Parent = nil
	end
end

local function walkTo(humanoid: Humanoid, root: BasePart, point: Vector3)
	local distance = MoveLogic.distance(root.Position.X, root.Position.Z, point.X, point.Z)
	destination = point
	walker = humanoid
	move = MoveLogic.start(point.X, point.Z, distance, os.clock())
	humanoid:MoveTo(point)
	showMarker(point)
end

local function updateHeld(humanoid: Humanoid, root: BasePart)
	local point = pickPoint()
	if not point then
		return
	end
	local distance = MoveLogic.distance(root.Position.X, root.Position.Z, point.X, point.Z)
	if MoveLogic.shouldRetarget(move, point.X, point.Z, distance, os.clock(), Config) then
		walkTo(humanoid, root, point)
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
		-- The default camera locks the cursor on right drag; unlock it so it can steer
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		updateHeld(humanoid, root)
	end

	local current = move
	if not current then
		return
	end

	local distance = MoveLogic.distance(root.Position.X, root.Position.Z, current.x, current.z)
	local action = MoveLogic.step(current, distance, os.clock(), holding, Config)
	if action == "refresh" then
		humanoid:MoveTo(destination)
	elseif action == "arrived" then
		clear()
	elseif action == "stalled" then
		-- Moving to where we already are stops the humanoid pushing against the obstacle
		humanoid:MoveTo(root.Position)
		clear()
	end
end

local function onInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseButton2 then
		return
	end

	local humanoid, root = getCharacterParts()
	local point = pickPoint()
	if humanoid and root and point then
		holding = true
		walkTo(humanoid, root, point)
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
	-- After the camera, so the raycast uses this frame's view
	RunService:BindToRenderStep("ClickToMove", Enum.RenderPriority.Camera.Value + 2, update)
end

return ClickToMove
