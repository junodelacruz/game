--!strict
-- When the character faces the camera, and how it turns there. Plain values only, so it can be tested without Roblox.

local FacingLogic = {}

export type Input = {
	aiming: boolean, -- the combat camera is on and aims the character (not unlocked, not ui)
	drawn: unknown, -- the character's SwordDrawn attribute
	alive: boolean,
	seated: boolean,
}

function FacingLogic.faceCamera(input: Input): boolean
	return input.aiming and input.drawn == true and input.alive and not input.seated
end

-- Degrees from current to target the short way round, -180 to 180
function FacingLogic.difference(current: number, target: number): number
	return (target - current + 180) % 360 - 180
end

-- The next yaw on the way from current to target, the short way round and at most maxStep. All in degrees.
function FacingLogic.turn(current: number, target: number, maxStep: number): number
	return current + math.clamp(FacingLogic.difference(current, target), -maxStep, maxStep)
end

export type State = {
	velocity: number, -- degrees per second, positive turns left
	turning: boolean, -- catching up with the camera
}

export type Settings = {
	smoothTime: number, -- seconds; about how far behind a turning camera the body follows
	maxRate: number, -- degrees per second
	actionRate: number, -- degrees per second while attacking or guarding
	deadZone: number, -- degrees the camera may turn before a standing body follows
}

local SETTLED = 0.5 -- degrees
local SETTLED_RATE = 5 -- degrees per second

function FacingLogic.rest(): State
	return { velocity = 0, turning = false }
end

-- A critically damped spring: it starts slowly, which reads as a short delay, and eases into the target
local function spring(
	current: number,
	velocity: number,
	target: number,
	deltaTime: number,
	settings: Settings
): (number, number)
	local omega = 2 / settings.smoothTime
	local x = omega * deltaTime
	local decay = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
	local difference = FacingLogic.difference(current, target)
	local reach = settings.maxRate * settings.smoothTime
	local change = -math.clamp(difference, -reach, reach)
	local goal = current - change
	local temp = (velocity + omega * change) * deltaTime
	local nextVelocity = (velocity - omega * temp) * decay
	local yaw = goal + (change + temp) * decay
	-- Never past where the camera is
	if (goal - current > 0) == (yaw > goal) then
		return goal, 0
	end
	return yaw, nextVelocity
end

-- The body's next yaw while it faces the camera. acting is an attack, charge or guard, which aim where the camera
-- does at once. moving is a movement key held, which ignores the dead zone.
function FacingLogic.follow(
	state: State,
	current: number,
	target: number,
	deltaTime: number,
	acting: boolean,
	moving: boolean,
	settings: Settings
): (number, State)
	if acting then
		return FacingLogic.turn(current, target, settings.actionRate * deltaTime), FacingLogic.rest()
	end
	local difference = math.abs(FacingLogic.difference(current, target))
	if not moving and not state.turning and difference <= settings.deadZone then
		return current, FacingLogic.rest()
	end
	local yaw, velocity = spring(current, state.velocity, target, deltaTime, settings)
	local settled = math.abs(FacingLogic.difference(yaw, target)) < SETTLED and math.abs(velocity) < SETTLED_RATE
	return yaw, { velocity = velocity, turning = not settled }
end

return FacingLogic
