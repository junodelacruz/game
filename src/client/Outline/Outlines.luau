--!strict
-- Draws the ink outline around tagged objects and player characters, on this client only.
-- The only code that makes Highlights: Roblox draws one per object, so two systems with their own would clash.
--
-- Highlights are reused, never destroyed. Adding or removing one can cause a lag spike; changing one is cheap.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Outline)
local LocalVisibility = require(script.Parent.Parent.Camera.LocalVisibility)
local OutlineSelection = require(script.Parent.OutlineSelection)

local Outlines = {}

type Candidate = OutlineSelection.Candidate<Instance>

local INK = Color3.fromRGB(table.unpack(Config.color))
local HOVER = Color3.fromRGB(table.unpack(Config.hoverColor))

local folder = Instance.new("Folder")
folder.Name = "Outlines"

local pool: { Highlight } = {}
local owners: { [number]: Instance } = {} -- which object each Highlight in the pool is on
local hovered: Instance? = nil
local sinceRefresh = math.huge
local silhouettes: { Instance } = {} -- drawn filled with silhouette, for the impact frames
local silhouette: Color3? = nil

local function bounds(instance: Instance): (Vector3?, number)
	if instance:IsA("Model") then
		local frame, size = instance:GetBoundingBox()
		return frame.Position, size.Magnitude / 2
	elseif instance:IsA("BasePart") then
		return instance.Position, instance.Size.Magnitude / 2
	end
	return nil, 0
end

-- Tagged objects and characters that are in the world. Asked again every time instead of tracked through
-- events, so respawning, streaming and moving things around need no code of their own.
local function findObjects(): { [Instance]: boolean }
	local objects: { [Instance]: boolean } = {}
	for _, instance in CollectionService:GetTagged(Config.tag) do
		if instance:IsDescendantOf(workspace) then
			objects[instance] = true
		end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and character:IsDescendantOf(workspace) then
			objects[character] = true
		end
	end
	return objects
end

-- Inside another outlined object, whose outline already goes around it. Roblox draws nested ones badly.
local function isNested(instance: Instance, objects: { [Instance]: boolean }): boolean
	local parent = instance.Parent
	while parent and parent ~= workspace do
		if objects[parent] then
			return true
		end
		parent = parent.Parent
	end
	return false
end

local function findCandidates(camera: Camera): { Candidate }
	-- Nearest to the character, not to the camera, which looks down from far away
	local character = Players.LocalPlayer.Character
	local origin = if character then character:GetPivot().Position else camera.CFrame.Position

	local candidates: { Candidate } = {}
	local objects = findObjects()
	for instance in objects do
		local center, radius = bounds(instance)
		if center and not isNested(instance, objects) then
			local offset = camera.CFrame:PointToObjectSpace(center)
			table.insert(candidates, {
				key = instance,
				right = offset.X,
				up = offset.Y,
				depth = -offset.Z,
				radius = radius,
				distance = (center - origin).Magnitude,
			})
		end
	end
	return candidates
end

local function newHighlight(): Highlight
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 1
	highlight.OutlineColor = INK
	highlight.OutlineTransparency = Config.transparency
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Enabled = false
	highlight.Parent = folder
	return highlight
end

local function refresh()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local size = camera.ViewportSize
	local view = OutlineSelection.view(camera.FieldOfView, size.X, size.Y, Config.viewMargin)
	local selected = OutlineSelection.select(findCandidates(camera), view, hovered, Config.budget)
	owners = OutlineSelection.assign(owners, selected)

	for slot in owners do
		while #pool < slot do
			table.insert(pool, newHighlight())
		end
	end
	for slot, highlight in pool do
		highlight.Adornee = owners[slot]
	end
end

local function update(deltaTime: number)
	sinceRefresh += deltaTime
	if sinceRefresh >= Config.refreshInterval then
		sinceRefresh = 0
		refresh()
	end

	for slot, highlight in pool do
		local owner = owners[slot]
		-- An outline around something faded would stay behind on its own
		highlight.Enabled = owner ~= nil and not LocalVisibility.isHidden(owner)
		highlight.OutlineColor = if owner ~= nil and owner == hovered then HOVER else INK
		local filled = silhouette ~= nil and owner ~= nil and table.find(silhouettes, owner) ~= nil
		highlight.FillTransparency = if filled then 0 else 1
		if filled then
			highlight.FillColor = silhouette :: Color3
		end
	end
end

-- Gives this object the hover color, tagged or not. nil for none.
function Outlines.setHovered(instance: Instance?)
	if instance ~= hovered then
		hovered = instance
		sinceRefresh = math.huge -- it may not have an outline yet
	end
end

-- Fills these outlined objects with one flat color until it is called again with none
function Outlines.setSilhouette(instances: { Instance }, color: Color3?)
	silhouettes, silhouette = instances, color
end

function Outlines.start()
	folder.Parent = workspace
	-- After LocalVisibility has decided what is hidden this frame
	RunService:BindToRenderStep("Outlines", Enum.RenderPriority.Camera.Value + 5, update)
end

return Outlines
