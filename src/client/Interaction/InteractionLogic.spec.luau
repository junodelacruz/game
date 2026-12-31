--!strict
local InteractionLogic = require("./InteractionLogic")

local tap: InteractionLogic.TapSettings = { tapMaxMove = 10, tapMaxTime = 0.4 }
local range: InteractionLogic.RangeSettings = { range = 8, maxHeightDifference = 6 }

local function expect<T>(actual: T, expected: T, name: string)
	assert(actual == expected, `{name}: expected {tostring(expected)}, got {tostring(actual)}`)
end

local function expectNear(actual: number, expected: number, name: string)
	assert(math.abs(actual - expected) < 1e-6, `{name}: expected {expected}, got {actual}`)
end

return {
	["isTap: short and still"] = function()
		expect(InteractionLogic.isTap(6, 8, 0.4, tap), true, "at both limits")
		expect(InteractionLogic.isTap(8, 8, 0.1, tap), false, "drag")
		expect(InteractionLogic.isTap(0, 0, 0.5, tap), false, "long press")
	end,
	["inRange: horizontal distance and height are separate limits"] = function()
		expect(InteractionLogic.inRange(0, 6, 8, range), true, "at both limits")
		expect(InteractionLogic.inRange(6, 0, 6, range), false, "too far")
		expect(InteractionLogic.inRange(0, -7, 0, range), false, "another floor")
	end,
	["standPoints: first one is on the character's side"] = function()
		local points = InteractionLogic.standPoints(10, 10, 10, 50, 5, 6)
		expect(#points, 6, "count")
		expectNear(points[1].x, 10, "x")
		expectNear(points[1].z, 15, "z")
	end,
	["standPoints: all different, on the circle, nearest first"] = function()
		local points = InteractionLogic.standPoints(0, 0, 30, 0, 5, 6)
		local previous = 0
		for i, point in points do
			expectNear(math.sqrt(point.x ^ 2 + point.z ^ 2), 5, `radius {i}`)
			local distance = math.sqrt((point.x - 30) ^ 2 + point.z ^ 2)
			assert(distance >= previous - 1e-6, `point {i} is nearer than the one before`)
			previous = distance
			for j = 1, i - 1 do
				local gap = math.abs(points[j].x - point.x) + math.abs(points[j].z - point.z)
				assert(gap > 0.1, `points {j} and {i} are the same`)
			end
		end
	end,
	["standPoints: character exactly on the NPC still gives real points"] = function()
		local point = InteractionLogic.standPoints(0, 0, 0, 0, 5, 6)[1]
		expectNear(math.sqrt(point.x ^ 2 + point.z ^ 2), 5, "radius")
	end,
	["locksControls: only during the conversation"] = function()
		expect(InteractionLogic.locksControls("approaching"), false, "approaching")
		expect(InteractionLogic.locksControls("confirming"), false, "confirming")
		expect(InteractionLogic.locksControls("talking"), true, "talking")
		expect(InteractionLogic.locksControls("finished"), true, "finished")
		expect(InteractionLogic.locksControls("closed"), false, "closed")
	end,
	["conversationChange: starts on yes and ends once"] = function()
		expect(InteractionLogic.conversationChange("approaching", "confirming"), nil, "confirmation")
		expect(InteractionLogic.conversationChange("confirming", "closed"), nil, "no")
		expect(InteractionLogic.conversationChange("confirming", "talking"), "started" :: any, "yes")
		expect(InteractionLogic.conversationChange("talking", "finished"), nil, "last line")
		expect(InteractionLogic.conversationChange("finished", "talking"), nil, "talk again")
		expect(InteractionLogic.conversationChange("talking", "closed"), "ended" :: any, "close early")
		expect(InteractionLogic.conversationChange("finished", "closed"), "ended" :: any, "close")
	end,
	["interrupted: moving stops the approach and the confirmation only"] = function()
		expect(InteractionLogic.interrupted("approaching", true, true, true), true, "approaching")
		expect(InteractionLogic.interrupted("confirming", true, true, true), true, "confirming")
		expect(InteractionLogic.interrupted("talking", true, true, true), false, "talking")
		expect(InteractionLogic.interrupted("confirming", true, true, false), false, "standing still")
	end,
	["interrupted: death or a removed NPC stops everything"] = function()
		for _, mode in { "approaching", "confirming", "talking", "finished" } :: { InteractionLogic.Mode } do
			expect(InteractionLogic.interrupted(mode, false, true, false), true, `{mode}, dead`)
			expect(InteractionLogic.interrupted(mode, true, false, false), true, `{mode}, NPC gone`)
		end
	end,
	["only a touch player's movement input counts as moving"] = function()
		expect(InteractionLogic.thumbstickMoving(true, 1, 0.1), true, "thumbstick")
		expect(InteractionLogic.thumbstickMoving(true, 0.05, 0.1), false, "deadzone")
		expect(InteractionLogic.thumbstickMoving(false, 1, 0.1), false, "WASD")
	end,
	["content: confirmation asks yes or no"] = function()
		local content = assert(InteractionLogic.content("confirming", "Guide", "Talk?", nil))
		expect(content.body, "Talk?", "body")
		expect(assert(content.primary).action, "accept" :: any, "yes")
		expect(content.secondary.action, "decline" :: any, "no")
		expect(content.boxAction, nil, "box")
	end,
	["content: a line shows the name, advances on the box and can be closed"] = function()
		local content = assert(InteractionLogic.content("talking", "Guide", "Talk?", "Hello."))
		expect(content.title, "Guide", "title")
		expect(content.body, "Hello.", "body")
		expect(content.primary, nil, "primary")
		expect(content.boxAction, "advance" :: any, "box")
		expect(content.secondary.action, "close" :: any, "close")
	end,
	["content: the end offers talk again and close"] = function()
		local content = assert(InteractionLogic.content("finished", "Guide", "Talk?", nil))
		expect(assert(content.primary).action, "talkAgain" :: any, "talk again")
		expect(content.secondary.action, "close" :: any, "close")
		expect(content.boxAction, nil, "box")
	end,
	["content: nothing before or after"] = function()
		expect(InteractionLogic.content("approaching", "Guide", "Talk?", nil), nil, "approaching")
		expect(InteractionLogic.content("closed", "Guide", "Talk?", nil), nil, "closed")
	end,
	["lookedAt: the NPC nearest to where the camera faces"] = function()
		local offsets = { { x = 3, z = 4 }, { x = 1, z = 5 } }
		expect(InteractionLogic.lookedAt(0, 1, offsets, 45), 2, "nearest to the middle")
		expect(InteractionLogic.lookedAt(1, 0, offsets, 60), 1, "turned toward the first")
	end,
	["lookedAt: nothing behind or far to the side, or with no NPC near"] = function()
		expect(InteractionLogic.lookedAt(0, 1, { { x = 0, z = -4 } }, 45), nil, "behind")
		expect(InteractionLogic.lookedAt(0, 1, { { x = 5, z = 4 } }, 45), nil, "to the side")
		expect(InteractionLogic.lookedAt(0, 1, {}, 45), nil, "none")
	end,
	["offersKey: only by key, alive, with nothing else going on"] = function()
		expect(InteractionLogic.offersKey(true, false, true, false), true, "ready")
		expect(InteractionLogic.offersKey(false, false, true, false), false, "out of combat")
		expect(InteractionLogic.offersKey(true, true, true, false), false, "already talking")
		expect(InteractionLogic.offersKey(true, false, false, false), false, "dead")
		expect(InteractionLogic.offersKey(true, false, true, true), false, "attacking")
	end,
	["hurt: a hit counts only for a conversation held in combat"] = function()
		expect(InteractionLogic.hurt(true, 100, 80), true, "hit")
		expect(InteractionLogic.hurt(true, 80, 90), false, "healed")
		expect(InteractionLogic.hurt(false, 100, 80), false, "out of combat")
	end,
}
