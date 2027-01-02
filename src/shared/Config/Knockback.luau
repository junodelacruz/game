--!strict
-- How far blows push (issue #196). Flat distances in studs, times in seconds; 0 turns one off. See
-- docs/systems/knockback.md.

return {
	duration = 0.2, -- how long a push takes; it starts fast and slows down
	wallClearance = 0.1, -- a player's push stops this far from a wall

	player = {
		hit = 1.5, -- a blow got through without a stun
		stagger = 4, -- a blow or a full meter stunned them
		block = 1, -- their guard stopped a blow
		recoil = 0.4, -- their own blow reached an enemy or its guard
		parried = 2, -- an enemy parried their blow
	},

	-- An enemy mid-swing that a blow did not stop is not pushed, so that its attack still arrives
	enemy = {
		hit = 1.2,
		stagger = 4, -- stunned, or left recovering by a full charge
		block = 0.8, -- its guard stopped a blow
		parried = 2, -- its own blow was parried
	},

	-- Attributes on the player, set by the server for their own client to carry out
	offsetAttribute = "Knockback", -- a flat Vector3: which way and how far
	timeAttribute = "KnockbackAt", -- in Workspace:GetServerTimeNow() time; set last
}
