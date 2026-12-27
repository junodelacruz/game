--!strict
-- Pure geometry of the over-the-shoulder shots: where the camera goes and what ends up where on screen.
-- Plain numbers only, so it runs under Lune as well as Roblox. Angles are in radians unless named otherwise.

local GlideLogic = require("../Camera/GlideLogic")

local ShotFraming = {}

export type Vec = GlideLogic.Vec

export type Shot = {
	side: number, -- 1 looks over the right shoulder, so the player is on the left of the screen; -1 mirrors that
	back: number,
	height: number,
}

export type Scene = {
	player: Vec, -- center of the head
	npc: Vec, -- center of the head
	fallbackX: number, -- direction from player to NPC if they stand on the same spot
	fallbackZ: number,
	aspect: number, -- screen width divided by height
	boxShare: number, -- share of the screen height taken by the dialogue box at the bottom, 0 to 1
}

export type View = { position: Vec, yaw: number, pitch: number }

export type Settings = {
	fieldOfView: number, -- degrees, vertical
	shots: { { back: number, height: number } },
	backSteps: { number },
	shoulderClearance: number,
	maxSide: number,
	headTop: number,
	chestDrop: number,
	shoulderWidth: number,
	screenMargin: number,
}

-- Every shot in the order to try: each distance and height over the right shoulder, then the left
function ShotFraming.shots(settings: Settings): { Shot }
	local shots: { Shot } = {}
	for _, base in settings.shots do
		for _, side in { 1, -1 } do
			table.insert(shots, { side = side, back = base.back, height = base.height })
		end
	end
	return shots
end

-- Unit direction along the ground from the player to the NPC, and the distance
local function pairDirection(scene: Scene): (number, number, number)
	local dx, dz = scene.npc.x - scene.player.x, scene.npc.z - scene.player.z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance < 0.1 then
		return scene.fallbackX, scene.fallbackZ, distance
	end
	return dx / distance, dz / distance, distance
end

-- The parts of both characters that must be seen: top of the head, chest and shoulders.
-- Lower bodies may be behind the dialogue box or a counter.
function ShotFraming.sightPoints(scene: Scene, settings: Settings): { Vec }
	local forwardX, forwardZ = pairDirection(scene)
	-- They face each other, so both have their shoulders across the line between them
	local shoulderX, shoulderZ = -forwardZ * settings.shoulderWidth, forwardX * settings.shoulderWidth
	local points: { Vec } = {}
	for _, head in { scene.player, scene.npc } do
		local chest = head.y - settings.chestDrop
		table.insert(points, { x = head.x, y = head.y + settings.headTop, z = head.z })
		table.insert(points, { x = head.x, y = head.y, z = head.z })
		table.insert(points, { x = head.x + shoulderX, y = chest, z = head.z + shoulderZ })
		table.insert(points, { x = head.x - shoulderX, y = chest, z = head.z - shoulderZ })
	end
	return points
end

function ShotFraming.view(shot: Shot, scene: Scene, settings: Settings): View
	local forwardX, forwardZ, distance = pairDirection(scene)
	local rightX, rightZ = -forwardZ, forwardX

	-- Far enough aside that the line to the NPC passes the player's shoulder. The closer they stand, the farther.
	local reach = math.max(distance, 0.5)
	local side = math.min(settings.shoulderClearance * (reach + shot.back) / reach, settings.maxSide) * shot.side

	local position = {
		x = scene.player.x - forwardX * shot.back + rightX * side,
		y = scene.player.y + shot.height,
		z = scene.player.z - forwardZ * shot.back + rightZ * side,
	}

	local function anglesTo(point: Vec): (number, number)
		return GlideLogic.lookAngles(point.x - position.x, point.y - position.y, point.z - position.z)
	end

	-- Sideways: look between the two
	local playerYaw = anglesTo(scene.player)
	local npcYaw = anglesTo(scene.npc)
	local yaw = playerYaw + GlideLogic.turnDelta(playerYaw, npcYaw) / 2

	-- Up and down: put the middle of what must be seen in the middle of the screen above the dialogue box
	local low, high = math.huge, -math.huge
	for _, point in ShotFraming.sightPoints(scene, settings) do
		local _, pitch = anglesTo(point)
		low, high = math.min(low, pitch), math.max(high, pitch)
	end
	local lift = math.atan(scene.boxShare * math.tan(math.rad(settings.fieldOfView) / 2))
	return { position = position, yaw = yaw, pitch = (low + high) / 2 - lift }
end

-- Where a point is on screen: x from -1 (left) to 1 (right), y from -1 (bottom) to 1 (top).
-- Nil when it is behind the camera.
function ShotFraming.project(view: View, point: Vec, aspect: number, fieldOfView: number): (number?, number?)
	local dx = point.x - view.position.x
	local dy = point.y - view.position.y
	local dz = point.z - view.position.z

	-- Undo the yaw, then the pitch. The camera then looks along -Z.
	local sinYaw, cosYaw = math.sin(view.yaw), math.cos(view.yaw)
	local x = dx * cosYaw - dz * sinYaw
	local ahead = -(dx * sinYaw + dz * cosYaw)
	local sinPitch, cosPitch = math.sin(view.pitch), math.cos(view.pitch)
	local y = dy * cosPitch - ahead * sinPitch
	local depth = ahead * cosPitch + dy * sinPitch
	if depth <= 0.1 then
		return nil, nil
	end

	local halfHeight = depth * math.tan(math.rad(fieldOfView) / 2)
	return x / (halfHeight * aspect), y / halfHeight
end

-- Is everything that must be seen on screen and above the dialogue box?
function ShotFraming.isFramed(view: View, scene: Scene, settings: Settings): boolean
	local limit = 1 - settings.screenMargin
	local bottom = -1 + 2 * scene.boxShare + settings.screenMargin
	for _, point in ShotFraming.sightPoints(scene, settings) do
		local x, y = ShotFraming.project(view, point, scene.aspect, settings.fieldOfView)
		if not x or not y or math.abs(x) > limit or y > limit or y < bottom then
			return false
		end
	end
	return true
end

-- The shot moved back just far enough to fit both on screen, for example when one stands higher.
-- Unchanged if no distance is enough.
function ShotFraming.fit(shot: Shot, scene: Scene, settings: Settings): Shot
	for _, step in settings.backSteps do
		local moved = { side = shot.side, back = shot.back * step, height = shot.height }
		if ShotFraming.isFramed(ShotFraming.view(moved, scene, settings), scene, settings) then
			return moved
		end
	end
	return shot
end

return ShotFraming
