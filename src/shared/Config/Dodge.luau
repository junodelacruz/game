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
	-- After a roll ends, the soonest the next may start. A press during a roll is remembered (Config/Combat buffer) and
	-- chains after this gap, which never has protection.
	gap = 0.1,
	-- From the start. The whole roll, so that a roll still on screen when the blade lands is never hit (issue #163).
	invulnerableTime = 0.5,

	-- A press counts from the time the client says it pressed, never from longer ago than lateWait. A hit is held for the
	-- player's ping plus lateMargin, at most lateWait, so that a press still on its way can count (see HitWait).
	lateWait = 0.15,
	lateMargin = 0.06, -- for jitter and the frames on both sides

	-- The speed at the start as a share of the average. It falls evenly to 2 minus this, so the distance stays the same.
	startSpeed = 1.5,

	-- What limits rolling again and again. Each roll costs, and it fills again once delay has passed since the start of
	-- the last one: 4 rolls from full, then one every 1.6 s.
	stamina = { max = 100, cost = 25, regen = 30, delay = 0.8 }, -- regen is per second
	-- Temporary bar, built in code until the HUD (#77); just above the stagger meter (Config/Guard bar)
	bar = { width = 220, height = 5, fromBottom = 110, color = { 120, 200, 110 } },

	-- A client's requests can arrive a little closer together than they were made
	cooldownSlack = 0.1,
}
