--!strict
-- The sparks of a blocked or parried hit. Distances in studs, times in seconds, angles in degrees. GuardShape has the
-- shapes over time, GuardSparkView draws them. See docs/systems/guard.md.

local BLACK = Color3.new(0, 0, 0)
local HOT = Color3.fromRGB(255, 244, 214)
local GOLD = Color3.fromRGB(255, 190, 90)

local core = {
	look = { color = HOT, transparency = 0, glow = 1, brightness = 3, zOffset = 1.6 },
	dark = { color = BLACK, transparency = 0.55, glow = 0, zOffset = 1.1 },
	darkScale = 1.8,
}

local sparks = {
	look = { color = HOT, transparency = 0, glow = 1, brightness = 2.5, zOffset = 1.4 },
	dark = { color = BLACK, transparency = 0.6, glow = 0, zOffset = 0.9 },
	darkScale = 2.6,
}

local embers = {
	look = { color = GOLD, transparency = 0, glow = 1, brightness = 2, zOffset = 1.2 },
	dark = { color = BLACK, transparency = 0.65, glow = 0, zOffset = 0.8 },
	darkScale = 2.6,
}

return {
	maxDistance = 120, -- from the camera; nothing is shown further away

	-- Where on the defender's blade the sparks start: the nearest place to the attacker, between from and to of the way
	-- to the tip
	blade = { from = 0.15, to = 0.85 },
	-- Where they start when there is no sword: from the defender's root, this far towards the attacker and up
	fallback = { forward = 1.5, up = 0.6 },

	floor = { reach = 8, bounce = 0.35 }, -- sparks bounce on the ground, keeping this share of their speed

	-- How sparks leave the blade: towards this mix of up and the attacker, then turned at random by up to spread
	aim = { up = 0.6, toAttacker = 0.4 },

	kinds = {
		block = {
			core = { points = 4, length = 1, width = 0.45, life = 3 / 30, style = core },
			sparks = {
				count = 14,
				life = { min = 0.16, max = 0.34 },
				speed = { min = 12, max = 26 },
				spread = 70,
				gravity = 55,
				drag = 3,
				trail = 0.05, -- seconds of its own path
				width = 0.11,
				style = sparks,
			},
			-- Slower, fewer and longer lived: what is left falling after the burst
			embers = {
				count = 5,
				life = { min = 0.3, max = 0.55 },
				speed = { min = 4, max = 10 },
				spread = 100,
				gravity = 40,
				drag = 2,
				trail = 0.04,
				width = 0.08,
				style = embers,
			},
			ring = nil :: any,
			light = { color = GOLD, brightness = 0.8, range = 9, fade = 0.1 },
		},
		parry = {
			core = { points = 4, length = 2.8, width = 1, life = 5 / 30, style = core },
			sparks = {
				count = 30,
				life = { min = 0.24, max = 0.52 },
				speed = { min = 20, max = 46 },
				spread = 85,
				gravity = 55,
				drag = 3,
				trail = 0.06,
				width = 0.16,
				style = sparks,
			},
			embers = {
				count = 10,
				life = { min = 0.45, max = 0.85 },
				speed = { min = 6, max = 15 },
				spread = 110,
				gravity = 40,
				drag = 2,
				trail = 0.045,
				width = 0.1,
				style = embers,
			},
			-- A ring already broken into arcs; only a parry has it
			ring = {
				pieces = 6,
				style = {
					look = { color = HOT, transparency = 0.15, glow = 0.8, brightness = 2, zOffset = 1.5 },
					dark = { color = BLACK, transparency = 0.75, glow = 0, zOffset = 1 },
					darkScale = 2.8,
				},
				radius = { from = 0.6, to = 3.6 },
				width = 0.22,
				life = 8 / 30,
				turn = 30,
				arcs = { { at = 15, span = 90 }, { at = 140, span = 65 }, { at = 240, span = 85 } },
			},
			light = { color = GOLD, brightness = 2, range = 14, fade = 0.18 },
		},
	},
}
