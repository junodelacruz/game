--!strict
-- How far the camera can go from a point before it would be inside a wall. Walls are what is solid and can
-- be seen: invisible boxes such as combat areas, decorations you can walk through and characters do not count.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local WorldQuery = require(script.Parent.Parent.Movement.WorldQuery)

local CameraCollision = {}

-- How many things that do not count one cast can pass through
local MAX_SKIPS = 20

-- offset is from the point to where the camera wants to be. radius is how close it may get to a wall.
function CameraCollision.distance(from: Vector3, offset: Vector3, radius: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	params.IgnoreWater = true

	for _ = 1, MAX_SKIPS do
		local result = workspace:Spherecast(from, radius, offset, params)
		if not result then
			break
		end
		local part = result.Instance
		local character = WorldQuery.findCharacter(part)
		if character then
			params:AddToFilter(character)
		elseif not part:IsA("Terrain") and part.Transparency >= Config.invisibleTransparency then
			params:AddToFilter(part)
		else
			return result.Distance
		end
	end
	return offset.Magnitude
end

return CameraCollision
