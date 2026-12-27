--!strict
-- Finds what stands between two points for the camera: everything that can be seen, solid or not.
-- Different from WorldQuery, which looks for what blocks walking.
-- Limit: Roblox queries never report parts with CanQuery off.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Camera)
local WorldQuery = require(script.Parent.Parent.Movement.WorldQuery)

local ViewProbe = {}

-- How many things one cast can pass through
local MAX_HITS = 40

-- Collects the results of several casts
export type Probe = {
	params: RaycastParams,
	blockers: { Instance }, -- parts, or whole models for characters
	terrain: boolean,
}

-- Player characters never count: during a conversation the others are hidden, and your own is in the shot
function ViewProbe.new(ignore: { Instance }): Probe
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	params:AddToFilter(ignore)
	for _, player in Players:GetPlayers() do
		if player.Character then
			params:AddToFilter(player.Character)
		end
	end
	return { params = params, blockers = {}, terrain = false }
end

local function isVisible(part: BasePart): boolean
	-- Not LocalTransparencyModifier: a blocker we made transparent is still a blocker
	if part.Transparency < Config.invisibleTransparency then
		return true
	end
	-- An invisible part can still carry a picture
	for _, child in part:GetChildren() do
		if child:IsA("Decal") and child.Transparency < Config.invisibleTransparency then
			return true
		end
	end
	return false
end

-- Repeats a cast until it finds nothing new
local function collect(probe: Probe, cast: () -> RaycastResult?)
	for _ = 1, MAX_HITS do
		local result = cast()
		if not result then
			return
		end
		local part = result.Instance
		if part:IsA("Terrain") then
			probe.terrain = true
			probe.params:AddToFilter(part)
		elseif isVisible(part) then
			local blocker = WorldQuery.findCharacter(part) or part
			table.insert(probe.blockers, blocker)
			probe.params:AddToFilter(blocker)
		else
			probe.params:AddToFilter(part)
		end
	end
end

-- Both ways, because a cast does not report a part it starts inside of
function ViewProbe.line(probe: Probe, from: Vector3, to: Vector3)
	collect(probe, function()
		return workspace:Raycast(from, to - from, probe.params)
	end)
	collect(probe, function()
		return workspace:Raycast(to, from - to, probe.params)
	end)
end

-- Like line, but with the width of the camera
function ViewProbe.sweep(probe: Probe, from: Vector3, to: Vector3, radius: number)
	collect(probe, function()
		return workspace:Spherecast(from, radius, to - from, probe.params)
	end)
	collect(probe, function()
		return workspace:Spherecast(to, radius, from - to, probe.params)
	end)
end

return ViewProbe
