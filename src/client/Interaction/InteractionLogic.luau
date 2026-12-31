--!strict
-- Pure decisions for talking to NPCs. Plain values only, so it runs under Lune as well as Roblox.

local InteractionLogic = {}

-- "approaching" comes before the dialogue; the rest are DialogueState phases
export type Mode = "approaching" | "new" | "confirming" | "talking" | "finished" | "closed"

export type Action = "open" | "accept" | "decline" | "advance" | "talkAgain" | "close"

export type Button = { label: string, action: Action }

-- What the dialogue box shows
export type Content = {
	title: string,
	body: string,
	primary: Button?,
	secondary: Button,
	boxAction: Action?, -- done when the box itself is pressed
}

export type RangeSettings = { range: number, maxHeightDifference: number }
export type TapSettings = { tapMaxMove: number, tapMaxTime: number }
export type Point = { x: number, z: number }

function InteractionLogic.isTap(dx: number, dy: number, elapsed: number, settings: TapSettings): boolean
	return math.sqrt(dx * dx + dy * dy) <= settings.tapMaxMove and elapsed <= settings.tapMaxTime
end

function InteractionLogic.inRange(dx: number, dy: number, dz: number, settings: RangeSettings): boolean
	return math.sqrt(dx * dx + dz * dz) <= settings.range and math.abs(dy) <= settings.maxHeightDifference
end

-- Evenly spaced points on a circle around the NPC, nearest to the character first.
-- Pathfinding to the NPC itself can fail, because its body is in the way.
function InteractionLogic.standPoints(
	npcX: number,
	npcZ: number,
	fromX: number,
	fromZ: number,
	distance: number,
	count: number
): { Point }
	local facing = math.atan2(fromZ - npcZ, fromX - npcX)
	local points: { Point } = {}
	for i = 0, count - 1 do
		-- Alternate sides: 0, 1, -1, 2, -2...
		local side = if i % 2 == 1 then 1 else -1
		local angle = facing + side * math.ceil(i / 2) * 2 * math.pi / count
		table.insert(points, { x = npcX + math.cos(angle) * distance, z = npcZ + math.sin(angle) * distance })
	end
	return points
end

-- During the conversation itself the player cannot move
function InteractionLogic.locksControls(mode: Mode): boolean
	return mode == "talking" or mode == "finished"
end

-- Did this change of mode start or end the conversation? Talking again does neither.
function InteractionLogic.conversationChange(from: Mode, to: Mode): "started" | "ended" | nil
	local was, is = InteractionLogic.locksControls(from), InteractionLogic.locksControls(to)
	if was == is then
		return nil
	end
	return if is then "started" else "ended"
end

-- The movement action also reports WASD, which must not count: desktop players move by clicking
function InteractionLogic.thumbstickMoving(touch: boolean, magnitude: number, deadzone: number): boolean
	return touch and magnitude > deadzone
end

-- Which NPC the camera looks at most directly, as an index into offsets, or nil if all are too far to the side.
-- lookX and lookZ are where the camera faces; each offset runs from the character to an NPC, seen from above.
function InteractionLogic.lookedAt(lookX: number, lookZ: number, offsets: { Point }, maxAngle: number): number?
	local best: number? = nil
	local bestAngle = math.rad(maxAngle)
	for i, offset in offsets do
		local dot = lookX * offset.x + lookZ * offset.z
		local cross = lookX * offset.z - lookZ * offset.x
		local angle = math.abs(math.atan2(cross, dot))
		if angle <= bestAngle then
			best, bestAngle = i, angle
		end
	end
	return best
end

-- Whether the talk key does something. busy is an attack, charge, roll, guard or stagger under way.
function InteractionLogic.offersKey(byKey: boolean, open: boolean, alive: boolean, busy: boolean): boolean
	return byKey and not open and alive and not busy
end

-- A hit ends a conversation held in combat, so nobody is attacked while locked in place
function InteractionLogic.hurt(byKey: boolean, lastHealth: number, health: number): boolean
	return byKey and health < lastHealth
end

-- Must the interaction stop now?
function InteractionLogic.interrupted(
	mode: Mode,
	characterAlive: boolean,
	npcPresent: boolean,
	playerMoving: boolean
): boolean
	if not characterAlive or not npcPresent then
		return true
	end
	return playerMoving and not InteractionLogic.locksControls(mode)
end

-- Nil when nothing should be shown
function InteractionLogic.content(mode: Mode, name: string, confirmText: string, line: string?): Content?
	if mode == "confirming" then
		return {
			title = "",
			body = confirmText,
			primary = { label = "Yes", action = "accept" },
			secondary = { label = "No", action = "decline" },
		}
	elseif mode == "talking" then
		return {
			title = name,
			body = line or "",
			secondary = { label = "Close", action = "close" },
			boxAction = "advance",
		}
	elseif mode == "finished" then
		return {
			title = name,
			body = "",
			primary = { label = "Talk again", action = "talkAgain" },
			secondary = { label = "Close", action = "close" },
		}
	end
	return nil
end

return InteractionLogic
