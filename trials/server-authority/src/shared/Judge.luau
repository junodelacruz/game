--!strict
-- Did a dodge beat a hit? Plain values only, so it can be tested without Roblox. All times are on the server's clock.

local Judge = {}

-- Protected from startedAt for window seconds
function Judge.protects(startedAt: number?, hitAt: number, window: number): boolean
	return startedAt ~= nil and startedAt <= hitAt and hitAt - startedAt < window
end

-- The moment a capped wait counts a press from: what the client claims, but never more than cap before it arrived
function Judge.claimed(arrivedAt: number, claim: number, cap: number): number
	return math.clamp(claim, arrivedAt - cap, arrivedAt)
end

-- The server judges at hitAt + cap, so a press that arrives after that is too late
function Judge.capped(arrivedAt: number?, claim: number?, hitAt: number, window: number, cap: number): boolean
	if not arrivedAt or not claim or arrivedAt > hitAt + cap then
		return false
	end
	return Judge.protects(Judge.claimed(arrivedAt, claim, cap), hitAt, window)
end

return Judge
