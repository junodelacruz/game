--!strict
-- Right-click-to-move and combat movement tuning. Distances in studs, times in seconds.

return {
	-- WASD in combat: InputBinding properties and Enum.KeyCode names
	combatKeys = { Up = "W", Down = "S", Left = "A", Right = "D" },
	-- With the sword drawn in combat, the character faces the camera and moves at these shares of its speed
	combatSpeed = { sideways = 0.85, backward = 0.7 },
	-- The weight of starting and stopping in combat; see MomentumLogic. Running straight forward uses transition below,
	-- which its clips are drawn for. The other directions have no clips and are short.
	combatMomentum = {
		startSpeed = 0.45, -- share of full speed on the first frame
		startTime = 0.25, -- seconds to full speed
		stopTime = 0.2, -- seconds to a halt once every key is released: about 2 studs at WalkSpeed 20
	},
	-- How the body follows the camera then; see FacingLogic.follow
	combatTurn = {
		smoothTime = 0.18, -- seconds; higher lags more behind the camera
		maxRate = 720, -- degrees per second
		actionRate = 1440, -- degrees per second to the aim while attacking or guarding
		deadZone = 12, -- degrees the camera may turn before a standing body follows
	},

	arriveRadius = 2, -- horizontal distance that counts as "there"

	-- MoveTo gives up after 8 seconds, so send it again before then
	refreshInterval = 6,

	-- Give up if the character gets no closer for this long, such as when walking into a wall
	stallTime = 1.5,
	stallDistance = 1, -- improvement smaller than this does not count

	holdInterval = 0.1, -- shortest time between destination updates while right click is held
	holdMinChange = 1, -- ignore updates that move the destination less than this
	holdPathInterval = 0.25, -- shortest time between path computations while held

	-- The start and stop of a clicked run outside combat (issue #65) and of W in combat (issue #230). The clips' feet hold the ground only at
	-- these speeds: assets/animation/locomotion/poses.py has the same numbers
	transition = {
		minDistance = 6, -- a shorter walk from standing has neither
		startSpeed = 0.2, -- share of the normal speed on the first frame
		startTime = 0.6, -- to reach the normal speed, over the three steps of the start clip
		startClipTime = 0.6, -- when the run takes over from the start clip
		stopDistance = 7, -- braking from full speed begins this far out: 6 studs of steps and skid at WalkSpeed 20
		stopTime = 0.6, -- how long those take, which the stop clip is drawn for
		stopSpeed = 0.2, -- the lowest share while braking, so it gets there
		stopShort = 1, -- the Humanoid halts about this far from where it was sent
	},

	rayLength = 1000, -- how far a click reaches from the camera
	maxSlope = 60, -- degrees from flat; a click on anything steeper, such as a wall, is ignored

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
}
