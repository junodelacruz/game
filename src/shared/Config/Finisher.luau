--!strict
-- The finisher (issue #167): a special move that ends a fight. Distances in studs, angles in degrees, times in seconds
-- from its start. See docs/systems/finisher.md.

return {
	remotes = { folder = "FinisherRemotes", finisher = "Finisher" }, -- in ReplicatedStorage, created by the server
	key = "G", -- an Enum.KeyCode name

	-- An enemy may be finished while its full stagger meter (or broken guard) holds it helpless, and also while its
	-- health is at most this share of its maximum; 0 leaves only the first
	lowHealthShare = 0.25,

	range = 8, -- between root parts, to start one
	rangeSlack = 2, -- the server allows this much more, because positions arrive late
	maxHeight = 4,

	distance = 4.8, -- the attacker stabs from this far in front of the enemy; the clips are made for it
	-- The attacker glides from where they stand to that spot, while the player's clip steps in place
	aside = 1, -- and this far to their own left, so that the blade, in the right hand, meets the middle of the chest
	walk = { time = 28 / 30, settle = 0.3 }, -- settle: how long it takes to turn to the enemy
	catchUp = 0.8, -- the clips make up the impact freeze over this long
	duration = 158 / 30, -- the attacker is locked, and safe from enemies, this long
	hitTime = 49 / 30, -- the blade arrives: impact frames, effects
	pullTime = 88 / 30, -- it comes out
	defeatTime = 116 / 30, -- the enemy is dead, and still staggering
	enemyLength = 216 / 30, -- the enemy's clip, which outlasts the attacker's

	-- Made by assets/animation/drafts/make_finisher_v5.py. "" plays a placeholder: the combo's thrust for the player (with
	-- no walking legs), the enemy's stagger for the enemy.
	clips = {
		player = "rbxassetid://94820640636118",
		enemy = "rbxassetid://90726515985275",
		priority = "Action4", -- an Enum.AnimationPriority name
		-- Blending into the clips and out of the attacker's, long enough not to pop
		fadeInTime = 0.2,
		fadeOutTime = 0.3,
	},

	-- Built by assets/sounds/finisher. "" plays the combo finisher's hit sound at hitTime.
	sounds = { hit = "rbxassetid://136436253184719", pull = "rbxassetid://121613776020806", volume = 1 },

	-- On the enemy model. openUntil and startedAt are in Workspace:GetServerTimeNow() time.
	openAttribute = "EnemyFinisherUntil",
	startedAttribute = "EnemyFinisherStartedAt",
	byAttribute = "EnemyFinisherBy", -- the UserId of the attacker

	cue = {
		label = "FINISH",
		height = 4.2, -- studs above the enemy's root
		size = 34, -- pixels
		ink = { 16, 13, 18 }, -- the outline color of docs/art-style.md
		paper = { 238, 232, 218 },
		accent = { 176, 36, 32 },
	},

	-- Impact frames: a short freeze in two inked tones on the killing blow, shown once. Each holds for time, then the
	-- picture eases back over fade. Fewer than three changes of brightness a second, so that it does not flash.
	impact = {
		frames = {
			{ tone = "paper", time = 0.12 }, -- black figures on paper
			{ tone = "ink", time = 0.16 }, -- white figures on ink
		},
		fade = 0.25,
		tones = {
			paper = { brightness = 0.35, contrast = 0.5, tint = { 250, 243, 226 }, figure = { 16, 13, 18 } },
			ink = { brightness = -0.45, contrast = 0.6, tint = { 226, 224, 235 }, figure = { 238, 232, 218 } },
		},
		slash = { color = { 176, 36, 32 }, thickness = 10, angle = -24 }, -- the red cut across the screen
	},
}
