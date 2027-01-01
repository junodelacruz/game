--!strict
-- Which turn-step clip a standing body plays while it turns, and how fast. Rates are in degrees a second, positive
-- turning left. Plain values only, so it can be tested without Roblox.

local TurnStepLogic = {}

export type Way = "left" | "right"

export type Settings = {
	authoredRate: number, -- the turn the clips are made for, where a planted foot stays put
	startRate: number, -- slower than this does not start a step
	stopRate: number, -- a step under way goes on until the turn is slower than this
	minSpeed: number, -- limits of the playback speed
	maxSpeed: number,
	smoothTime: number, -- seconds the measured rate is averaged over
}

-- The turn rate after a frame in which the body went from yaw `from` to `to`, averaged so that one jumpy frame does
-- not show
function TurnStepLogic.rate(previous: number, from: number, to: number, deltaTime: number, smoothTime: number): number
	if deltaTime <= 0 then
		return previous
	end
	local rate = ((to - from + 180) % 360 - 180) / deltaTime
	return previous + (rate - previous) * (1 - math.exp(-deltaTime / smoothTime))
end

function TurnStepLogic.pick(rate: number, current: Way?, standing: boolean, settings: Settings): Way?
	if not standing then
		return nil
	end
	local way: Way = if rate > 0 then "left" else "right"
	local needed = if way == current then settings.stopRate else settings.startRate
	return if math.abs(rate) > needed then way else nil
end

function TurnStepLogic.speed(rate: number, settings: Settings): number
	return math.clamp(math.abs(rate) / settings.authoredRate, settings.minSpeed, settings.maxSpeed)
end

return TurnStepLogic
