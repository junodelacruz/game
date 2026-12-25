--!strict
-- Right-click-to-move tuning. Distances in studs, times in seconds.

return {
	arriveRadius = 2, -- horizontal distance that counts as "there"

	-- MoveTo gives up after 8 seconds, so send it again before then
	refreshInterval = 6,

	-- Give up if the character gets no closer for this long, such as when walking into a wall
	stallTime = 1.5,
	stallDistance = 1, -- improvement smaller than this does not count

	holdInterval = 0.1, -- shortest time between destination updates while right click is held
	holdMinChange = 1, -- ignore updates that move the destination less than this
	holdPathInterval = 0.25, -- shortest time between path computations while held

	rayLength = 1000, -- how far a click reaches from the camera

	-- Pathfinding agent. Used when there is no clear straight line.
	agentRadius = 2,
	agentHeight = 5,
	waypointSpacing = 4,

	waypointRadius = 2, -- horizontal distance that counts as reaching a waypoint
	waypointHeight = 4, -- and the most it may be above or below the feet
	maxRetries = 3, -- new paths tried for one destination when blocked or stuck

	-- Straight-line check
	maxStep = 2, -- tallest rise or drop walked without pathfinding
	directWidth = 2, -- width that must be free of walls
	groundSampleSpacing = 2, -- how often the ground is checked along the line

	markerSize = 2,
	markerColor = { 90, 220, 255 }, -- red, green, blue
	failedMarkerColor = { 255, 80, 80 }, -- no way to get there
	failedMarkerTime = 1.5,
}
