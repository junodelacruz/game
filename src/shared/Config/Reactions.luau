--!strict
-- The hit reaction clips (issue #115), the same for players and enemies. Published under A6 Atelier. See
-- docs/systems/hit-reactions.md.

return {
	-- Seen by the player who was hit, over its own run and idle: none of these clips moves the hips or legs
	player = {
		front = "rbxassetid://139363795655944", -- 0.3 s
		left = "rbxassetid://75902651512213", -- 0.3 s
		right = "rbxassetid://138447295888171", -- 0.3 s
		stagger = "rbxassetid://80774824910768", -- 0.6 s
		heavyDamage = 25, -- a hit of at least this stuns: the Swordsman's heavy thrust and red sweep
		-- Enum.AnimationPriority names. Under the attacks and the roll, which it must not hide; over the guard only while
		-- that is up, for a blow that goes through it
		priority = "Action",
		guardingPriority = "Action3",
		-- Attributes on the player, set by the server: which clip, then when, which is what says there was a hit
		clipAttribute = "HitReaction",
		timeAttribute = "HitReactionAt", -- in Workspace:GetServerTimeNow() time
	},

	-- Played by the server on the enemy. It stands still while it flinches or is parried, so those move the whole body;
	-- it may walk off before a stagger is over, so that one leaves the legs alone.
	enemy = {
		front = "rbxassetid://125372386602823", -- 0.3 s
		left = "rbxassetid://114590552063307", -- 0.3 s
		right = "rbxassetid://77523534033912", -- 0.3 s
		stagger = "rbxassetid://80774824910768", -- 0.6 s
		parried = "rbxassetid://126839801886897", -- parriedLength, slowed to last the whole recovery from a parry; a parried player plays it too
		parriedLength = 0.6, -- seconds
		heavyDamage = 35, -- a hit of at least this stuns: the combo's finisher, a full charge and the dash swing
		priority = "Action3",
	},

	staggerLength = 0.6, -- seconds; the stagger clip, slowed to last the whole stun of Config/Stun
	frontHalfAngle = 45, -- degrees each side of the facing that count as from the front; farther round is a side
	fadeTime = 0.05, -- seconds
}
