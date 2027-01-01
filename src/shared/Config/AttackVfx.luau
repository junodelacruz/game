--!strict
-- The effects of the sword attacks. Distances are in studs, angles in degrees, times in seconds.
-- See docs/systems/attack-vfx.md for the layers.

local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)

return {
	startMarker = "SlashStart", -- the animation marker that starts a slash
	maxDistance = 150, -- from the camera; further away nothing is shown

	-- The glint on the sword's tip while an attack winds up. It is over about when the slash starts, 6 to 8 frames in.
	glint = {
		sword = "StarterSword", -- the part's name in the character
		tip = Vector3.new(-0.24, 2, 0), -- on the sword
		delay = 0.5 / 30, -- after the attack's clip starts
		scales = { 1, 1, 1, 1.4 }, -- for each attack of the combo
		-- Core: gone within a few frames
		star = {
			count = 2,
			length = 1.5,
			width = 0.32,
			life = 3 / 30,
			look = { color = WHITE, transparency = 0, glow = 1, brightness = 3, zOffset = 1.6 },
			dark = { color = BLACK, transparency = 0.6, glow = 0, zOffset = 1.1 },
			darkScale = 2,
		},
		-- Form and tail: an almost closed circle that opens, then breaks
		ring = {
			pieces = 8,
			radius = { from = 0.35, to = 0.95 },
			width = 0.1,
			life = 7 / 30,
			turn = 40,
			arcs = { { at = 0, span = 175 }, { at = 180, span = 175 } },
			look = { color = WHITE, transparency = 0.05, glow = 0.6, brightness = 2, zOffset = 1.5 },
			dark = { color = BLACK, transparency = 0.7, glow = 0, zOffset = 1 },
			darkScale = 2.6,
		},
		-- Form and motion: the cross turns inside it
		cross = {
			count = 4,
			length = 0.75,
			width = 0.09,
			delay = 1 / 30,
			life = 6 / 30,
			turn = 35,
			look = { color = WHITE, transparency = 0.05, glow = 0.6, brightness = 2, zOffset = 1.5 },
			dark = { color = BLACK, transparency = 0.7, glow = 0, zOffset = 1 },
			darkScale = 2.6,
		},
		-- Debris: small slivers that fly out
		flecks = {
			count = 5,
			from = 0.5,
			to = 1.5,
			length = 0.35,
			width = 0.07,
			life = 5 / 30,
			look = { color = WHITE, transparency = 0, glow = 0.6, brightness = 2, zOffset = 1.5 },
			dark = { color = BLACK, transparency = 0.7, glow = 0, zOffset = 1 },
			darkScale = 2.4,
		},
		-- Light, and contact: it shines on the blade and the hands
		light = { color = WHITE, brightness = 1.2, range = 6, fade = 4 / 30 },
	},

	-- The warning of an enemy attack that only one answer stops (issue #154), on its sword tip until the blade arrives
	tell = {
		sword = "StarterSword", -- the part's name in the enemy
		tip = Vector3.new(-0.24, 2, 0), -- on the sword
		kinds = {
			-- turn: degrees the cross is turned; the shape differs too, for those who cannot tell the colours apart
			unblockable = { color = Color3.fromRGB(255, 45, 35), turn = 45 }, -- dodge it
			undodgeable = { color = Color3.fromRGB(50, 140, 255), turn = 0 }, -- block or parry it
			-- Not a kind: an attack that breaks a held guard (issue #165). Parry it or roll
			breaksGuard = { color = Color3.fromRGB(255, 180, 30), turn = 22.5 },
		},
		-- Kept small and dim: much bigger or brighter covers the enemy (Studio playtest of issue #154)
		arm = { length = 0.7, width = 0.16 },
		-- Closes from the one radius to the other as the blade comes
		ring = { pieces = 8, from = 1.4, to = 0.3, width = 0.08 },
		pulse = { share = 0.12, rate = 4 }, -- of the arm's length, times a second
		look = { brightness = 1.5, glow = 0.6 }, -- of the coloured lines
		dark = { transparency = 0.5 }, -- the black copy behind
		darkScale = 2.4, -- how much wider it is
		light = { brightness = 1, range = 6 },
	},

	slash = {
		-- reveal lasts from SlashStart to the hit in every clip. The slash follows the character during it, then
		-- stays where it is.
		timing = { reveal = 3 / 30, hold = 3 / 30, fade = 8 / 30 },
		drift = 0.7, -- how far it moves on, outward or forward, over its whole life
		pieces = 8, -- beams along each ribbon; the width is exact where they meet
		segments = 5, -- straight parts of each beam

		-- One shape for each attack of the combo, relative to the root part. An arc sweeps between two angles from
		-- straight ahead, right being positive. pitch lifts
		-- the far side and roll the right side. bank turns its face up, towards the
		-- camera, which would otherwise see a level arc edge-on. width is the widest point, peak of
		-- the way along. A thrust goes from start to stop; it begins out by the sword hip, because straight ahead the
		-- body hides it from the combat camera.
		shapes = {
			{
				kind = "arc",
				center = Vector3.new(0, 0.2, -1),
				radius = 7,
				from = 105,
				to = -85,
				pitch = 18,
				roll = 30,
				bank = 15,
				width = 2.3,
				peak = 0.6,
			},
			{
				kind = "arc",
				center = Vector3.new(0, -0.6, -0.5),
				radius = 7,
				from = -105,
				to = 105,
				pitch = 15,
				roll = 4,
				bank = 25,
				width = 2.3,
				peak = 0.6,
			},
			{
				kind = "arc",
				center = Vector3.new(0, 0.4, -1),
				radius = 7,
				from = 100,
				to = -90,
				pitch = 18,
				roll = -38,
				bank = 15,
				width = 2.3,
				peak = 0.6,
			},
			-- Straight down the middle. roll 90 stands the arc up, so 90 degrees is overhead and 0 straight ahead
			{
				kind = "arc",
				center = Vector3.new(0.1, 0, -0.5),
				radius = 7,
				from = 105,
				to = -10,
				pitch = 0,
				roll = 90,
				bank = 30,
				width = 2.3,
				peak = 0.6,
			},
		},

		-- Shapes for the hits of the charged slash and the dash swing (Config/Attack), the finisher, and enemy attacks whose clips the combo's do not match,
		-- named by the attack's slash. Its effect still gives the sound and the hit flash, which a shape's push, if it has one, points the
		-- way its own blade goes. Fitted to the blade tip in the exported poses.
		named = {
			-- A spear of light from the sword hip to the target: the charged slash's second hit, the finisher's stab and the
			-- enemies' thrusts
			thrust = {
				kind = "thrust",
				start = Vector3.new(5, -1.7, 3),
				stop = Vector3.new(0.3, -0.2, -10),
				width = 1.6,
				peak = 0.35,
				push = Vector3.new(0, 0.2, -1),
			},
			-- The dash swing's first hit: rising from the lower left to the upper right
			rising = {
				kind = "arc",
				center = Vector3.new(0, 0.4, -1),
				radius = 7,
				from = -100,
				to = 90,
				pitch = 18,
				roll = 38,
				bank = 15,
				width = 2.3,
				peak = 0.6,
				push = Vector3.new(0.7, 1, -0.5),
			},
			-- Its second: a full level turn around the character, left to right, ending past the front. Wider and larger
			-- than the others, because the body hides the blade
			spin = {
				kind = "arc",
				center = Vector3.new(0, 0, 0),
				radius = 8,
				from = -200,
				to = 160,
				pitch = 4,
				roll = 0,
				bank = 25,
				width = 2.6,
				peak = 0.75,
				push = Vector3.new(1, 0.1, -0.5),
			},
			-- Red sweep: level, from the right of the swinger to its left
			sweepLeft = {
				kind = "arc",
				center = Vector3.new(0, 0.4, -0.5),
				radius = 7,
				from = 105,
				to = -90,
				pitch = 10,
				roll = -4,
				bank = 25,
				width = 2.3,
				peak = 0.6,
				push = Vector3.new(-1, 0.1, -0.5), -- as in hit.attacks: seen from the attacker, right being positive
			},
			-- Delayed cut: straight down. roll 90 stands the arc up, so 90 degrees is overhead and 0 straight ahead
			overhead = {
				kind = "arc",
				center = Vector3.new(0.7, 0, -0.5),
				radius = 7,
				from = 105,
				to = -10,
				pitch = 0,
				roll = 90,
				bank = 30,
				width = 2.3,
				peak = 0.6,
			},
		},

		-- The layers, back to front. A ribbon fills the lane from-to of the shape's width: 0 is the outer edge of an
		-- arc and 1 the inner, and a thrust is centred on 0. The form is split into strands that lie edge to edge
		-- until they shrink, so it comes apart along its length. tears are the joints where a ribbon breaks across,
		-- and how far into the fade. start and stop limit it to a part of the sweep, trail to a length behind the
		-- leading end. fadeScale makes a ribbon wear away faster or slower than timing.fade.
		ribbons = {
			arc = {
				-- dark backdrop, in two steps
				{
					from = -0.35,
					to = 1.4,
					color = BLACK,
					transparency = 0.8,
					glow = 0,
					zOffset = -1.6,
					fadeScale = 0.55,
				},
				{
					from = -0.15,
					to = 1.18,
					color = BLACK,
					transparency = 0.7,
					glow = 0,
					zOffset = -1.3,
					fadeScale = 0.6,
				},
				-- form
				{
					from = 0,
					to = 0.3,
					color = WHITE,
					transparency = 0,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 1,
					tears = { { joint = 5, at = 0.35 } },
				},
				{
					from = 0.3,
					to = 0.72,
					color = WHITE,
					transparency = 0.05,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.75,
					tears = { { joint = 3, at = 0.1 }, { joint = 6, at = 0.45 } },
				},
				{
					from = 0.72,
					to = 1,
					color = WHITE,
					transparency = 0.15,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.9,
					tears = { { joint = 4, at = 0.2 } },
				},
				-- streaks
				{
					from = -0.24,
					to = -0.18,
					color = WHITE,
					transparency = 0.1,
					glow = 0.5,
					brightness = 2,
					zOffset = 0.05,
					fadeScale = 1.1,
					start = 0.08,
					stop = 0.95,
				},
				{
					from = -0.5,
					to = -0.46,
					color = WHITE,
					transparency = 0.35,
					glow = 0.5,
					brightness = 2,
					zOffset = 0.05,
					fadeScale = 0.8,
					start = 0.2,
					stop = 0.8,
				},
				{
					from = 1.2,
					to = 1.28,
					color = WHITE,
					transparency = 0.15,
					glow = 0.5,
					brightness = 2,
					zOffset = 0.05,
					fadeScale = 1,
					start = 0,
					stop = 0.85,
				},
				{
					from = 1.5,
					to = 1.55,
					color = WHITE,
					transparency = 0.35,
					glow = 0.5,
					brightness = 2,
					zOffset = 0.05,
					fadeScale = 0.7,
					start = 0.15,
					stop = 0.7,
				},
				-- core
				{
					from = 0.12,
					to = 0.5,
					color = WHITE,
					transparency = 0,
					glow = 1,
					brightness = 4,
					zOffset = 0.1,
					trail = 0.55,
					hold = 1 / 30,
					fadeScale = 0.35,
				},
			},
			thrust = {
				{
					from = -0.75,
					to = 0.75,
					color = BLACK,
					transparency = 0.8,
					glow = 0,
					zOffset = -1.6,
					fadeScale = 0.55,
				},
				{
					from = -0.6,
					to = 0.6,
					color = BLACK,
					transparency = 0.7,
					glow = 0,
					zOffset = -1.3,
					fadeScale = 0.65,
				},
				{
					from = -0.5,
					to = -0.17,
					color = WHITE,
					transparency = 0.1,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.85,
					tears = { { joint = 4, at = 0.2 } },
				},
				{
					from = -0.17,
					to = 0.2,
					color = WHITE,
					transparency = 0,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 1,
					tears = { { joint = 6, at = 0.4 } },
				},
				{
					from = 0.2,
					to = 0.5,
					color = WHITE,
					transparency = 0.1,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.75,
					tears = { { joint = 3, at = 0.1 } },
				},
				-- streaks from all around that close in on the point: they start cone studs from a line straight behind
				-- it, spin degrees around that line
				{
					from = -0.056,
					to = 0.056,
					color = WHITE,
					transparency = 0.1,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.9,
					start = 0.1,
					stop = 0.75,
					spin = 15,
					cone = 4.2,
				},
				{
					from = -0.040,
					to = 0.040,
					color = WHITE,
					transparency = 0.25,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.7,
					start = 0.25,
					stop = 0.7,
					spin = 60,
					cone = 5,
				},
				{
					from = -0.064,
					to = 0.064,
					color = WHITE,
					transparency = 0.1,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 1,
					start = 0.05,
					stop = 0.8,
					spin = 100,
					cone = 4,
				},
				{
					from = -0.048,
					to = 0.048,
					color = WHITE,
					transparency = 0.15,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.8,
					start = 0.15,
					stop = 0.7,
					spin = 150,
					cone = 4.6,
				},
				{
					from = -0.040,
					to = 0.040,
					color = WHITE,
					transparency = 0.3,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.7,
					start = 0.3,
					stop = 0.8,
					spin = 195,
					cone = 5.2,
				},
				{
					from = -0.048,
					to = 0.048,
					color = WHITE,
					transparency = 0.2,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.9,
					start = 0.1,
					stop = 0.65,
					spin = 235,
					cone = 3.6,
				},
				{
					from = -0.048,
					to = 0.048,
					color = WHITE,
					transparency = 0.2,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.8,
					start = 0.2,
					stop = 0.8,
					spin = 285,
					cone = 4,
				},
				{
					from = -0.056,
					to = 0.056,
					color = WHITE,
					transparency = 0.2,
					glow = 0.5,
					brightness = 2,
					zOffset = 0,
					fadeScale = 0.65,
					start = 0.08,
					stop = 0.7,
					spin = 330,
					cone = 4.8,
				},
				{
					from = -0.2,
					to = 0.2,
					color = WHITE,
					transparency = 0,
					glow = 1,
					brightness = 4,
					zOffset = 0.1,
					trail = 0.7,
					hold = 1 / 30,
					fadeScale = 0.35,
				},
			},
		},

		-- Debris: slivers thrown off the leading end when the sweep is over
		slivers = {
			count = 6,
			life = 0.22,
			length = 1.1,
			width = 0.12,
			speed = { min = 10, max = 24 },
			spread = 35, -- degrees off the sweep's direction
			from = 0.6, -- the part of the sweep they come from, up to its end
		},

		-- Contact: a scratch on the ground under the part of an arc that comes this close to it
		scratch = { reach = 1.6, width = 0.3, lift = 0.05, fade = 0.35 },

		light = { color = WHITE, brightness = 1, range = 12, forward = 4, fade = 0.08 },
	},

	-- Where an attack lands. Everything but the sparks, the smoke and the ground ring faces the camera.
	hit = {
		-- Damage belongs to a swing that began at most maxDelay ago and is this close, root part to root part
		maxDelay = 0.6,
		maxReach = 11,
		enemyMaxReach = 19, -- the same for a player an enemy hit; an attack that follows a roll reaches farther
		-- The attacker holds the pose for the attack's freeze (below), then catches up with the combo's timing
		freezeCatchUp = 0.1,

		-- One for each attack of the combo: how long the hit freezes the attacker, how big it is, and which way it knocks
		-- things, from the attacker's point of view (right, up, back)
		attacks = {
			{ freeze = 0.05, scale = 1, push = Vector3.new(-1, -0.4, -0.5) },
			{ freeze = 0.05, scale = 1, push = Vector3.new(1, 0.1, -0.5) },
			{ freeze = 0.05, scale = 1, push = Vector3.new(-0.7, 1, -0.5) },
			{ freeze = 0.05, scale = 1.35, push = Vector3.new(0, -1, -0.5) },
		},
		towardAttacker = 0.9, -- from the middle of the target
		height = 0.4,

		-- Core: a star of wide points, the brightest thing in the effect
		core = {
			points = 4,
			length = 2.6,
			width = 1.2,
			life = 5 / 30,
			look = { color = WHITE, transparency = 0, glow = 1, brightness = 3, zOffset = 1.6 },
			dark = { color = BLACK, transparency = 0.6, glow = 0, zOffset = 1.2 },
			darkScale = 1.5,
		},
		-- Form and motion: spikes that shoot out, longer along the push
		spikes = {
			count = 10,
			length = { min = 2, max = 3.4 },
			stretch = 0.7, -- the extra share of length along the push
			width = 0.22,
			life = 6 / 30,
			look = { color = WHITE, transparency = 0, glow = 0.5, brightness = 2, zOffset = 1.8 },
			dark = { color = BLACK, transparency = 0.7, glow = 0, zOffset = 1.1 },
			darkScale = 2.4,
		},
		-- Form and tail: rings already broken into arcs, which spread, shrink and break again. Angles in degrees.
		rings = {
			pieces = 6,
			look = { color = WHITE, transparency = 0.25, glow = 0.5, brightness = 2, zOffset = 1.6 },
			dark = { color = BLACK, transparency = 0.8, glow = 0, zOffset = 1 },
			darkScale = 2.6,
			list = {
				{
					radius = { from = 1.6, to = 4.2 },
					width = 0.26,
					life = 11 / 30,
					turn = 25,
					arcs = { { at = 20, span = 85 }, { at = 125, span = 60 }, { at = 215, span = 95 } },
				},
				{
					radius = { from = 1, to = 2.9 },
					width = 0.16,
					life = 9 / 30,
					turn = -35,
					arcs = { { at = 70, span = 110 }, { at = 250, span = 80 } },
				},
			},
		},
		-- Contact: a ring on the ground under the target
		ground = {
			reach = 6, -- not shown when the ground is further below
			lift = 0.06,
			look = { color = WHITE, transparency = 0.35, glow = 0.5, brightness = 1.5, zOffset = 0 },
			ring = {
				radius = { from = 1.5, to = 4.5 },
				width = 0.3,
				life = 9 / 30,
				turn = 20,
				arcs = { { at = 0, span = 90 }, { at = 130, span = 70 }, { at = 235, span = 80 } },
			},
		},
		-- Debris
		sparks = {
			count = 12,
			life = { min = 0.18, max = 0.4 },
			speed = { min = 14, max = 34 },
			spread = 50, -- degrees off the push
			gravity = 60,
			length = 0.05, -- seconds of its own path
			width = 0.13,
			look = { color = WHITE, transparency = 0, glow = 0.5, brightness = 2.5, zOffset = 0.5 },
			dark = { color = BLACK, transparency = 0.6, glow = 0, zOffset = 0.2 },
			darkScale = 2.4,
		},
		-- Tail: mist that spreads and thins out; see Mist. The first layer is the soft dark one behind.
		-- A hit comes timing.reveal after its slash starts, so these lives end the mist together with the slash.
		smoke = {
			texture = "rbxasset://textures/particles/smoke_main.dds",
			layers = {
				{
					count = 5,
					color = Color3.fromRGB(35, 37, 45),
					size = { { at = 0, value = 0.8 }, { at = 0.25, value = 2.4 }, { at = 1, value = 3.4 } },
					transparency = { { at = 0, value = 0.82 }, { at = 0.3, value = 0.88 }, { at = 1, value = 1 } },
					life = NumberRange.new(0.22, 0.34),
					speed = NumberRange.new(3, 11),
					spread = Vector2.new(75, 75),
					drag = 5,
					rise = 2,
					zOffset = -0.6,
				},
				{
					count = 10,
					color = Color3.fromRGB(235, 238, 245),
					size = { { at = 0, value = 0.5 }, { at = 0.25, value = 1.7 }, { at = 1, value = 2.8 } },
					transparency = { { at = 0, value = 0.5 }, { at = 0.25, value = 0.7 }, { at = 1, value = 1 } },
					life = NumberRange.new(0.25, 0.38),
					speed = NumberRange.new(4, 15),
					spread = Vector2.new(70, 70),
					drag = 5,
					rise = 2.5,
					zOffset = 0.4,
				},
			},
		},
		light = { color = WHITE, brightness = 0.8, range = 12, fade = 0.1 },
	},
}
