--!strict
-- The disc on the ground that shows where you clicked, or that you cannot get there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Movement)

local Marker = {}

local marker: Part? = nil
-- Counts changes, so an old timer does not hide a newer marker
local shown = 0

local function createMarker(): Part
	local part = Instance.new("Part")
	part.Name = "MoveMarker"
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.2, Config.markerSize, Config.markerSize)
	part.Material = Enum.Material.Neon
	part.Transparency = 0.3
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false -- so clicks and other raycasts pass through it
	part.CanTouch = false
	part.CastShadow = false
	return part
end

local function place(position: Vector3, color: { number })
	local part = marker or createMarker()
	marker = part
	shown += 1
	part.Color = Color3.fromRGB(color[1], color[2], color[3])
	-- A cylinder's round faces point along X, so turn it to lie flat
	part.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	part.Parent = workspace
end

function Marker.hide()
	shown += 1
	if marker then
		marker.Parent = nil
	end
end

function Marker.show(position: Vector3)
	place(position, Config.markerColor)
end

-- Shown briefly when there is no way to the clicked point
function Marker.showFailed(position: Vector3)
	place(position, Config.failedMarkerColor)
	local this = shown
	task.delay(Config.failedMarkerTime, function()
		if shown == this then
			Marker.hide()
		end
	end)
end

return Marker
