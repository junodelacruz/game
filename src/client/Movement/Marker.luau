--!strict
-- The wind spiral that shows where you clicked, red if you cannot get there.
-- The animation math lives in MarkerMath; this only draws it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.ClickMarker)
local MarkerMath = require(script.Parent.MarkerMath)
local WorldQuery = require(script.Parent.WorldQuery)

local Marker = {}

-- Room for the line thickness beyond the outer radius
local SIZE = Config.outerRadius * 2.2
-- Sharper costs more, because each CanvasGroup is redrawn every frame. It cannot exceed 1024 pixels across
local PIXELS_PER_STUD = math.min(Config.pixelsPerStud, math.floor(1024 / SIZE))

type Copy = {
	group: CanvasGroup,
	segments: { Frame },
	count: number, -- segments in each crescent
}

type Effect = {
	part: Part,
	copies: { Copy },
	ring: Frame,
	stroke: UIStroke,
	color: Color3,
	started: number,
	connection: RBXScriptConnection?,
}

local current: Effect? = nil
-- The surface under the last shown point, reused if that point turns out to be unreachable
local lastPosition: Vector3? = nil
local lastNormal = Vector3.yAxis

local function destroy()
	local effect = current
	if not effect then
		return
	end
	current = nil
	if effect.connection then
		effect.connection:Disconnect()
	end
	effect.part:Destroy()
end

local function surfaceNormal(position: Vector3): Vector3
	if position == lastPosition then
		return lastNormal
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return Vector3.yAxis
	end
	-- Look at the point again from the camera, going a little past it
	local offset = position - camera.CFrame.Position
	local result = WorldQuery.raycast(camera.CFrame.Position, offset + offset.Unit)
	lastPosition = position
	lastNormal = if result then result.Normal else Vector3.yAxis
	return lastNormal
end

-- Lies on the surface, with its top face pointing away from it
local function surfaceCFrame(position: Vector3): CFrame
	local normal = surfaceNormal(position)
	local reference = if math.abs(normal.Y) < 0.99 then Vector3.yAxis else Vector3.xAxis
	local right = normal:Cross(reference).Unit
	return CFrame.fromMatrix(position + normal * Config.surfaceOffset, right, normal)
end

local function roundFrame(parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

local function createEffect(color: Color3): Effect
	local part = Instance.new("Part")
	part.Name = "MoveMarker"
	part.Size = Vector3.new(SIZE, 0.05, SIZE)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false -- so clicks and other raycasts pass through it
	part.CanTouch = false
	part.CastShadow = false

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0 -- same color in shadow and at night
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = part

	-- Pieces inside a group are opaque and the group is faded as a whole,
	-- so where pieces overlap does not show up darker
	local copies: { Copy } = {}
	for index = 1, #MarkerMath.copies do
		local group = Instance.new("CanvasGroup")
		group.Size = UDim2.fromScale(1, 1)
		group.BackgroundTransparency = 1
		group.GroupTransparency = 1
		group.ZIndex = #MarkerMath.copies - index + 1 -- the main spiral on top
		group.Parent = gui

		local segments = {}
		local count = MarkerMath.segmentCount(Config.segments, MarkerMath.copies[index].detail)
		for _ = 1, MarkerMath.crescents * count do
			table.insert(segments, roundFrame(group))
		end
		table.insert(copies, { group = group, segments = segments, count = count })
	end

	local ring = roundFrame(gui)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.BackgroundTransparency = 1
	ring.Visible = false
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = math.max(1, 0.03 * Config.outerRadius * PIXELS_PER_STUD)
	stroke.Parent = ring

	return {
		part = part,
		copies = copies,
		ring = ring,
		stroke = stroke,
		color = color,
		started = os.clock(),
		connection = nil,
	}
end

local function drawCopy(copy: Copy, p: number, opacity: number, color: Color3)
	local alpha = MarkerMath.fade(p) * opacity
	copy.group.GroupTransparency = 1 - alpha
	copy.group.Visible = alpha > 0
	if alpha <= 0 then
		return
	end

	local state = MarkerMath.state(p, Config.outerRadius)
	local middle = SIZE / 2
	local next = 1
	for crescent = 1, MarkerMath.crescents do
		for index = 1, copy.count do
			local segment = MarkerMath.segment(state, crescent, index, copy.count)
			local frame = copy.segments[next]
			frame.Position =
				UDim2.fromOffset((middle + segment.x) * PIXELS_PER_STUD, (middle + segment.y) * PIXELS_PER_STUD)
			-- Longer by the thickness, so the round ends of neighbors cover the joint
			frame.Size = UDim2.fromOffset(
				(segment.length + segment.thickness) * PIXELS_PER_STUD,
				segment.thickness * PIXELS_PER_STUD
			)
			frame.Rotation = segment.angle
			frame.BackgroundColor3 = color
			next += 1
		end
	end
end

local function draw(effect: Effect)
	local p = (os.clock() - effect.started) / Config.duration
	if p >= MarkerMath.finish then
		destroy()
		return
	end

	for index, copy in effect.copies do
		local settings = MarkerMath.copies[index]
		drawCopy(copy, p - settings.delay, settings.opacity, effect.color)
	end

	local ripple = MarkerMath.ripple(p, Config.outerRadius)
	effect.ring.Visible = ripple ~= nil
	if ripple then
		local diameter = ripple.radius * 2 * PIXELS_PER_STUD
		effect.ring.Size = UDim2.fromOffset(diameter, diameter)
		effect.stroke.Color = effect.color
		effect.stroke.Transparency = 1 - ripple.opacity
	end
end

-- Replaces any running animation with a new one
local function play(position: Vector3, color: { number })
	destroy()
	local effect = createEffect(Color3.fromRGB(color[1], color[2], color[3]))
	current = effect
	effect.part.CFrame = surfaceCFrame(position)
	draw(effect)
	effect.part.Parent = workspace
	effect.connection = RunService.RenderStepped:Connect(function()
		draw(effect)
	end)
end

-- restart is true for a new click. Otherwise (the button is held) a running animation
-- moves to the new point and carries on, so that dragging does not keep it at its start.
function Marker.show(position: Vector3, restart: boolean)
	local effect = current
	if restart or not effect then
		lastPosition = nil -- the camera or the world may have changed since
		play(position, Config.color)
		return
	end
	effect.color = Color3.fromRGB(Config.color[1], Config.color[2], Config.color[3])
	effect.part.CFrame = surfaceCFrame(position)
end

-- There is no way to the point
function Marker.showFailed(position: Vector3)
	play(position, Config.failedColor)
end

return Marker
