--!strict
-- The hit reaction clips (issues #115 and #216), the same for players and enemies. Published under A6 Atelier. See
-- docs/systems/hit-reactions.md.

return {
	-- Seen by the player who was hit, over its own run and idle: none of these clips moves the hips or legs
	player = {
		front = "rbxassetid://116941716883178", -- 0.3 s
		left = "rbxassetid://97989333037820", -- 0.3 s
		right = "rbxassetid://127788821217716", -- 0.3 s
		stagger = "rbxassetid://82370413095122", -- staggerLength
		heavyDamage = 30, -- a hit of at least this stuns: the Swordsman's heavy thrust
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
		front = "rbxassetid://137374733284495", -- 0.3 s
		left = "rbxassetid://119511879676760", -- 0.3 s
		right = "rbxassetid://103930704412161", -- 0.3 s
		stagger = "rbxassetid://82370413095122", -- staggerLength
		parried = "rbxassetid://108891579534698", -- parriedLength, sped up or slowed to last the whole recovery from a parry; a parried player plays it too
		parriedLength = 1.1, -- seconds; made as long as Config/Guard parryRecovery
		heavyDamage = 35, -- a hit of at least this stuns: the combo's finisher, a full charge and the dash swing
		priority = "Action3",
	},

	staggerLength = 2, -- seconds; the stagger clip, made as long as a stun and stretched to last whatever it shows
	frontHalfAngle = 45, -- degrees each side of the facing that count as from the front; farther round is a side
	fadeTime = 0.05, -- seconds
}
