--!strict
-- The camera during a conversation. Distances in studs, times in seconds.
-- The glide itself (duration, easing) is in Config/Camera, because every camera switch uses it.

return {
	fieldOfView = 45, -- degrees, vertical

	-- Shots in the order to try, each over the right shoulder first and then the left.
	-- back is behind the player's head, height is above it.
	shots = {
		{ back = 5, height = 1 }, -- default
		{ back = 3.5, height = 0.8 }, -- pulled in
		{ back = 5, height = 3 }, -- raised
		{ back = 2.5, height = 0.2 }, -- pulled in and low, for low ceilings
		{ back = 3, height = 4.5 }, -- steep, for tight corners
	},
	-- If the two do not fit on screen, back is multiplied by the first of these that is enough
	backSteps = { 1, 1.3, 1.6, 2, 2.5 },

	shoulderClearance = 2.2, -- how far from the player's center the view of the NPC passes
	maxSide = 7, -- farthest the camera goes to the side

	-- What must be seen of each character, measured from the center of the head
	headTop = 0.7,
	chestDrop = 1.2,
	shoulderWidth = 0.9,

	dialogueBoxHeight = 204, -- pixels from the bottom of the screen to the top of the box in DialogueView
	screenMargin = 0.04, -- empty edge around the characters; 1 is half the screen

	-- Characters turning toward each other
	turnTime = 0.5,
	turnEasing = "sine" :: "sine" | "cubic",

	-- Blocked views
	cameraRadius = 0.5, -- free space needed around the camera
	checkInterval = 0.1, -- time between checks of the current shot
	blockedDelay = 0.3, -- ignore blocks shorter than this
	minShotTime = 1, -- shortest time between shot changes
	minImprovement = 2, -- if both are blocked, how many fewer blockers make a change worth it
	fadeHold = 0.5, -- a blocker stays transparent this long after it leaves the view

	-- Ranking when no shot is clear; each blocking object costs 1
	terrainCost = 100, -- terrain cannot be made transparent
	unframedCost = 50, -- a character is off screen or behind the dialogue box
}
