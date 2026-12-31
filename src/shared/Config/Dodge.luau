--!strict
-- The dodge roll. Distances in studs, times in seconds. See docs/systems/dodge.md.

return {
	remotes = {
		folder = "DodgeRemotes", -- in ReplicatedStorage, created by the server
		dodge = "Dodge",
	},

	key = "LeftShift", -- an Enum.KeyCode name

	-- The roll, as long as duration. It has the markers TakeOff and Land, for effects.
	clip = "rbxassetid://74118282620102",
	clipPriority = "Action3", -- an Enum.AnimationPriority name; above the attacks
	fadeInTime = 0.05,
	fadeOutTime = 0.12,

	distance = 12, -- out of an enemy swing's reach
	duration = 0.5,
	cooldown = 1, -- from the start of one roll to the start of the next
	-- From the start. The whole roll, so that a roll still on screen when the blade lands is never hit (issue #163).
	invulnerableTime = 0.5,

	-- A press counts from the time the client says it pressed, never from longer ago than lateWait. A hit is held for the
	-- player's ping plus lateMargin, at most lateWait, so that a press still on its way can count (see HitWait).
	lateWait = 0.15,
	lateMargin = 0.06, -- for jitter and the frames on both sides

	-- The speed at the start as a share of the average. It falls evenly to 2 minus this, so the distance stays the same.
	startSpeed = 1.5,

	-- A client's requests can arrive a little closer together than they were made
	cooldownSlack = 0.1,
}
