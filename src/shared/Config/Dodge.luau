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
	invulnerableTime = 0.35, -- from the start; the rest of the roll can be hit

	-- A hit is held this long, so that a press that is still on its way can count. It counts from the time the client says
	-- it pressed, never from longer ago than this. A cheater can dodge this late; a longer wait also delays damage.
	lateWait = 0.15,

	-- The speed at the start as a share of the average. It falls evenly to 2 minus this, so the distance stays the same.
	startSpeed = 1.5,

	-- A client's requests can arrive a little closer together than they were made
	cooldownSlack = 0.1,
}
