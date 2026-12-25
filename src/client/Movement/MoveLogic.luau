--!strict
-- Pure click-to-move decisions. Plain values only, so it runs under Lune as well as Roblox.
-- Positions are x and z only: walking is judged on the ground plane, ignoring height.

local MoveLogic = {}

export type Settings = {
	arriveRadius: number,
	refreshInterval: number,
	stallTime: number,
	stallDistance: number,
	holdInterval: number,
	holdMinChange: number,
}

-- One walk toward one destination
export type Move = {
	x: number,
	z: number,
	issuedAt: number, -- when MoveTo was last sent
	bestDistance: number, -- closest the character has been so far
	progressAt: number, -- when bestDistance last improved
}

export type Action = "continue" | "refresh" | "arrived" | "stalled"

function MoveLogic.distance(x1: number, z1: number, x2: number, z2: number): number
	return math.sqrt((x2 - x1) ^ 2 + (z2 - z1) ^ 2)
end

function MoveLogic.start(x: number, z: number, distance: number, now: number): Move
	return { x = x, z = z, issuedAt = now, bestDistance = distance, progressAt = now }
end

-- Call every frame while walking. Updates the move and says what to do next.
-- "refresh" means send MoveTo again; "arrived" and "stalled" mean the walk is over.
function MoveLogic.step(move: Move, distance: number, now: number, holding: boolean, settings: Settings): Action
	-- While held, the player is still steering, so never finish or give up
	if not holding and distance <= settings.arriveRadius then
		return "arrived"
	end

	if holding or distance <= move.bestDistance - settings.stallDistance then
		move.bestDistance = distance
		move.progressAt = now
	elseif now - move.progressAt >= settings.stallTime then
		return "stalled"
	end

	if now - move.issuedAt >= settings.refreshInterval then
		move.issuedAt = now
		return "refresh"
	end

	return "continue"
end

-- While right click is held: is the point under the mouse worth a new destination?
function MoveLogic.shouldRetarget(
	move: Move?,
	x: number,
	z: number,
	distanceFromCharacter: number,
	now: number,
	settings: Settings
): boolean
	-- Holding the mouse on your own feet would otherwise restart the walk every frame
	if distanceFromCharacter <= settings.arriveRadius then
		return false
	end
	if not move then
		return true
	end
	if now - move.issuedAt < settings.holdInterval then
		return false
	end
	return MoveLogic.distance(move.x, move.z, x, z) >= settings.holdMinChange
end

-- Should a UI element under the mouse swallow the click?
-- Invisible layout frames often cover the whole screen, so only things the player can see or press count.
-- contentTransparency is the image or text transparency, or 1 if there is no image or text.
function MoveLogic.blocksClick(
	interactive: boolean,
	backgroundTransparency: number,
	contentTransparency: number
): boolean
	return interactive or backgroundTransparency < 1 or contentTransparency < 1
end

return MoveLogic
