--!strict
-- Talking to NPCs. Distances in studs, times in seconds, screen distances in pixels.

return {
	-- How Studio marks an NPC: this tag on the Model, plus a string attribute with its registry id
	tag = "NPC",
	idAttribute = "NpcId",

	range = 8, -- horizontal distance at which the character stops and the conversation can open
	maxHeightDifference = 6, -- so an NPC on another floor does not count as near
	sightHeight = 1.5, -- the "can they see each other" line runs this far above both centers, over counters

	-- Places around the NPC to run to, tried nearest first
	standDistance = 5, -- less than range
	standPointCount = 6,
	standDrop = 10, -- how far below the NPC's center to look for ground

	-- A touch is a tap if it is short and still. Anything else is a camera drag or the thumbstick.
	tapMaxMove = 12,
	tapMaxTime = 0.4,

	-- In combat, on keyboard and mouse, this key talks to the NPC the camera looks at
	talkKey = "E", -- an Enum.KeyCode name
	lookAngle = 45, -- degrees to either side of where the camera faces that still count as looking at it
	hintHeight = 4, -- how far above the NPC's center the hint floats

	thumbstickDeadzone = 0.1, -- thumbstick input (0 to 1) below this does not count as moving
}
