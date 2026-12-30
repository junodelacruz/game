--!strict
-- Which sword animation plays, and how fast. Takes plain values, so it runs under Lune as well as Roblox.

local SwordAnimationLogic = {}

export type Track = "idle" | "run"
export type Swap = "draw" | "sheathe"
export type Lengths = { run: number, back: number, left: number, right: number } -- seconds; "run" is the forward clip

-- Humanoid states (Enum.HumanoidStateType names) in which a character is on the ground, standing or running
local GROUNDED: { [string]: boolean } = {
	Running = true, -- also the state of a character standing still
	RunningNoPhysics = true,
	Landed = true,
}

-- drawn is the character's drawn attribute, which is nil until it has a sword.
-- nil means neither plays, so Animate's animations show.
function SwordAnimationLogic.pick(
	drawn: unknown,
	state: string,
	speed: number,
	health: number,
	movingSpeed: number
): Track?
	if drawn ~= true or health <= 0 or not GROUNDED[state] then
		return nil
	end
	return if speed > movingSpeed then "run" else "idle"
end

-- The clip to play when the drawn attribute goes from was to drawn, or nil for none. Whatever is playing stops.
-- nil for a new sword and for a dead character. playing is the clip still running, elapsed seconds into it.
function SwordAnimationLogic.transition(
	was: unknown,
	drawn: unknown,
	health: number,
	playing: Swap?,
	elapsed: number,
	playingSwapTime: number
): Swap?
	if type(was) ~= "boolean" or type(drawn) ~= "boolean" or was == drawn or health <= 0 then
		return nil
	end
	local wanted: Swap = if drawn then "draw" else "sheathe"
	-- Turned back before the sword changed place: the server moves nothing, so there is nothing to act out
	if playing and playing ~= wanted and elapsed < playingSwapTime then
		return nil
	end
	return wanted
end

-- Playback speed that keeps the feet on the ground, as Animate does for its run:
-- in proportion to the character's speed, and slower for longer legs (a higher HipHeight)
function SwordAnimationLogic.runRate(
	speed: number,
	hipHeight: number,
	referenceSpeed: number,
	referenceRate: number,
	referenceHipHeight: number
): number
	return speed / referenceSpeed * referenceRate / (hipHeight / referenceHipHeight)
end

-- The graph's MoveX (right is positive) and MoveY (forward is positive) when moving toward (moveX, moveZ) while looking
-- toward (lookX, lookZ), both in world x and z and any length. Their sizes add up to 1, so a diagonal is an even mix.
-- nil when not moving, which has no direction.
function SwordAnimationLogic.direction(moveX: number, moveZ: number, lookX: number, lookZ: number): (number?, number?)
	local right = lookX * moveZ - lookZ * moveX
	local forward = lookX * moveX + lookZ * moveZ
	local squared = right * right + forward * forward
	if squared < 1e-6 then
		return nil, nil
	end
	return right * math.abs(right) / squared, forward * math.abs(forward) / squared
end

-- Moves value toward target by at most step
function SwordAnimationLogic.approach(value: number, target: number, step: number): number
	return value + math.clamp(target - value, -step, step)
end

-- Strides per second of the graph at playback speed 1. It keeps its clips in step, and a stride then takes the average
-- of their lengths.
function SwordAnimationLogic.strideRate(moveX: number, moveY: number, lengths: Lengths): number
	local side = math.abs(moveX) * (if moveX > 0 then lengths.right else lengths.left)
	local along = math.abs(moveY) * (if moveY > 0 then lengths.run else lengths.back)
	-- Halfway between opposite directions the shares add up to less than 1, and the rest is spread over every clip
	local rest = 1 - math.abs(moveX) - math.abs(moveY)
	local average = (lengths.run + lengths.back + lengths.left + lengths.right) / 4
	return 1 / (side + along + rest * average)
end

-- Playback speed that takes one frame to bring the graph from phase to wanted, both parts of a stride from 0 to 1.
-- A graph cannot be set to a point of its stride. Always forward. nil when it is close enough.
function SwordAnimationLogic.catchUpSpeed(
	phase: number,
	wanted: number,
	strideRate: number,
	deltaTime: number,
	tolerance: number
): number?
	local ahead = (wanted - phase) % 1
	if ahead < tolerance or ahead > 1 - tolerance or deltaTime <= 0 then
		return nil
	end
	return ahead / strideRate / deltaTime
end

return SwordAnimationLogic
