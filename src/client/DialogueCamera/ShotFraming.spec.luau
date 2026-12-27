--!strict
local Config = require("../../shared/Config/DialogueCamera")
local ShotFraming = require("./ShotFraming")

-- Uses the real config, so a change there that breaks the picture fails here
local settings: ShotFraming.Settings = Config

local function newScene(distance: number, npcHeight: number, width: number, height: number): ShotFraming.Scene
	return {
		player = { x = 10, y = 5, z = 20 },
		npc = { x = 10 + distance * 0.6, y = 5 + npcHeight, z = 20 - distance * 0.8 },
		fallbackX = 0,
		fallbackZ = -1,
		aspect = width / height,
		boxShare = Config.dialogueBoxHeight / height,
	}
end

local function expectScreen(view: ShotFraming.View, point: ShotFraming.Vec, x: number, y: number, name: string)
	local actualX, actualY = ShotFraming.project(view, point, 1, 90)
	assert(actualX and actualY, `{name}: behind the camera`)
	assert(math.abs(actualX - x) < 1e-6 and math.abs(actualY - y) < 1e-6, `{name}: got {actualX}, {actualY}`)
end

local function screenX(view: ShotFraming.View, point: ShotFraming.Vec, scene: ShotFraming.Scene): number
	local x = ShotFraming.project(view, point, scene.aspect, settings.fieldOfView)
	return assert(x, "in front of the camera")
end

local function depthOf(view: ShotFraming.View, point: ShotFraming.Vec): number
	return math.sqrt((point.x - view.position.x) ^ 2 + (point.z - view.position.z) ^ 2)
end

return {
	["shots: the default, then the other shoulder"] = function()
		local shots = ShotFraming.shots(settings)
		assert(#shots == 2 * #settings.shots, "both shoulders for each")
		assert(shots[1].side == 1 and shots[2].side == -1, "right shoulder first")
		assert(shots[1].back == shots[2].back and shots[1].height == shots[2].height, "mirrored")
	end,
	["project: the center, the sides and behind"] = function()
		local view = { position = { x = 0, y = 0, z = 0 }, yaw = 0, pitch = 0 }
		expectScreen(view, { x = 0, y = 0, z = -5 }, 0, 0, "center")
		expectScreen(view, { x = 5, y = 5, z = -5 }, 1, 1, "top right corner")
		assert(ShotFraming.project(view, { x = 0, y = 0, z = 5 }, 1, 90) == nil, "behind")
	end,
	["project: follows yaw and pitch"] = function()
		-- Yaw 90 looks along -X
		local view = { position = { x = 0, y = 0, z = 0 }, yaw = math.rad(90), pitch = math.rad(45) }
		expectScreen(view, { x = -3, y = 3, z = 0 }, 0, 0, "center")
	end,
	["view: player on the left and closer, NPC on the right"] = function()
		local scene = newScene(6, 0, 1920, 1080)
		local view = ShotFraming.view(ShotFraming.shots(settings)[1], scene, settings)
		assert(screenX(view, scene.player, scene) < -0.1, "player left")
		assert(screenX(view, scene.npc, scene) > 0.1, "NPC right")
		assert(depthOf(view, scene.player) < depthOf(view, scene.npc), "player in the foreground")
	end,
	["view: the other shoulder mirrors it"] = function()
		local scene = newScene(6, 0, 1920, 1080)
		local view = ShotFraming.view(ShotFraming.shots(settings)[2], scene, settings)
		assert(screenX(view, scene.player, scene) > 0.1, "player right")
		assert(screenX(view, scene.npc, scene) < -0.1, "NPC left")
	end,
	["view: the player does not cover the NPC"] = function()
		for _, distance in { 3, 5, 8 } do
			local scene = newScene(distance, 0, 1920, 1080)
			local view = ShotFraming.view(ShotFraming.shots(settings)[1], scene, settings)
			-- Distance from the player to the line between the camera and the NPC, seen from above
			local dx, dz = scene.npc.x - view.position.x, scene.npc.z - view.position.z
			local px, pz = scene.player.x - view.position.x, scene.player.z - view.position.z
			local gap = math.abs(dx * pz - dz * px) / math.sqrt(dx * dx + dz * dz)
			assert(gap > 1.3, `{distance} studs apart: gap is {gap}`)
		end
	end,
	["view: standing on the same spot gives real numbers"] = function()
		local scene = newScene(0, 0, 1920, 1080)
		local view = ShotFraming.view(ShotFraming.shots(settings)[1], scene, settings)
		for _, value in { view.position.x, view.position.y, view.position.z, view.yaw, view.pitch } do
			assert(value == value and math.abs(value) < 1000, "a real number")
		end
	end,
	["fit: both are above the dialogue box at every talking distance and common window size"] = function()
		for _, size in { { 1920, 1080 }, { 2560, 1080 }, { 1280, 720 }, { 1024, 768 }, { 1000, 600 } } do
			for _, distance in { 2.5, 4, 5, 6.5, 8 } do
				for index, shot in ShotFraming.shots(settings) do
					local scene = newScene(distance, 0, size[1], size[2])
					local view = ShotFraming.view(ShotFraming.fit(shot, scene, settings), scene, settings)
					assert(
						ShotFraming.isFramed(view, scene, settings),
						`shot {index}, {distance} studs, {size[1]}x{size[2]}`
					)
				end
			end
		end
	end,
	["fit: the default shot works with the NPC higher or lower"] = function()
		for _, height in { -4, -2, 2, 4 } do
			local scene = newScene(6, height, 1920, 1080)
			local shot = ShotFraming.fit(ShotFraming.shots(settings)[1], scene, settings)
			assert(ShotFraming.isFramed(ShotFraming.view(shot, scene, settings), scene, settings), `{height} studs`)
		end
	end,
	["fit: leaves a shot that already fits alone, and gives up unchanged"] = function()
		local shot = ShotFraming.shots(settings)[1]
		assert(ShotFraming.fit(shot, newScene(6, 0, 1920, 1080), settings).back == shot.back, "fits")
		assert(ShotFraming.fit(shot, newScene(6, 60, 1920, 1080), settings).back == shot.back, "hopeless")
	end,
}
