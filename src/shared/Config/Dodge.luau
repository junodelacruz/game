--!strict
-- The dodge roll. Distances in studs, times in seconds. See docs/systems/dodge.md.

return {
	remotes = {
		folder = "DodgeRemotes", -- in ReplicatedStorage, created by the server
		dodge = "Dodge",
	},

	key = "LeftShift", -- an Enum.KeyCode name

	distance = 12, -- out of an enemy swing's reach
	duration = 0.5,
	cooldown = 1, -- from the start of one roll to the start of the next
	invulnerableTime = 0.35, -- from the start; the rest of the roll can be hit

	-- The speed at the start as a share of the average. It falls evenly to 2 minus this, so the distance stays the same.
	startSpeed = 1.5,

	-- A client's requests can arrive a little closer together than they were made
	cooldownSlack = 0.1,
}
