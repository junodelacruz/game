--!strict
-- Dust under feet: when a running step lands, and when an attack plants a foot. Distances in studs, times in seconds.
-- See docs/systems/attack-vfx.md.

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local DARK = Color3.fromRGB(45, 42, 42)
local PALE = Color3.fromRGB(236, 232, 224)

return {
	maxDistance = 90, -- from the camera
	groundReach = 1.2, -- how far below the foot the ground may be

	-- A running step lands when the foot comes back down to land, after having been above lift. Heights are above the
	-- ground the character stands on. The forward run holds a planted foot at up to 0.35, and strafing lifts one to only 0.57.
	step = {
		lift = 0.5,
		land = 0.4,
		minSpeed = 8, -- studs per second
		scale = 0.8,
		upward = 0.35, -- how steeply the dust is kicked up; it goes back, against the running direction
	},

	-- The foot each attack of the combo plants at its marker, and how hard
	plantMarker = "FootDown",
	plants = {
		{ foot = "RightFoot", scale = 1 },
		{ foot = "RightFoot", scale = 0.7 }, -- it hardly leaves the ground
		{ foot = "LeftFoot", scale = 1 },
		{ foot = "RightFoot", scale = 1.5 },
	},

	-- The foot that kicks up dust at each marker of the roll, and how hard
	dodge = {
		TakeOff = { foot = "LeftFoot", scale = 1 },
		Land = { foot = "RightFoot", scale = 1.4 },
	},

	-- The front foot's skid to a stop, between these markers of the stop clip
	skid = {
		foot = "LeftFoot",
		startMarker = "SkidStart",
		endMarker = "SkidEnd",
		interval = 0.05, -- seconds between puffs
		scale = 0.9,
		upward = 0.3, -- how steeply the dust is thrown forward
	},

	-- The layers; see Mist. tint is how much of the ground's own color a layer takes.
	kick = { -- a running step
		texture = SMOKE,
		layers = {
			{ -- dark backdrop
				count = 2,
				color = DARK,
				tint = 0.3,
				size = { { at = 0, value = 0.5 }, { at = 0.3, value = 1.2 }, { at = 1, value = 1.9 } },
				transparency = { { at = 0, value = 0.8 }, { at = 0.4, value = 0.88 }, { at = 1, value = 1 } },
				life = NumberRange.new(0.22, 0.34),
				speed = NumberRange.new(2, 5),
				spread = Vector2.new(35, 20),
				drag = 5,
				rise = 1,
				zOffset = -0.4,
			},
			{ -- form and tail
				count = 5,
				color = PALE,
				tint = 0.35,
				size = { { at = 0, value = 0.3 }, { at = 0.3, value = 1 }, { at = 1, value = 1.8 } },
				transparency = { { at = 0, value = 0.45 }, { at = 0.3, value = 0.68 }, { at = 1, value = 1 } },
				life = NumberRange.new(0.25, 0.42),
				speed = NumberRange.new(3, 9),
				spread = Vector2.new(35, 20),
				drag = 5,
				rise = 1.5,
				zOffset = 0.1,
			},
			{ -- debris
				count = 3,
				color = DARK,
				tint = 0.6,
				size = { { at = 0, value = 0.16 }, { at = 1, value = 0.1 } },
				transparency = { { at = 0, value = 0 }, { at = 0.7, value = 0.1 }, { at = 1, value = 1 } },
				life = NumberRange.new(0.2, 0.35),
				speed = NumberRange.new(6, 12),
				spread = Vector2.new(30, 25),
				drag = 0,
				rise = -45,
				zOffset = 0.2,
			},
		},
	},
	burst = { -- a planted foot: low and outward all around
		texture = SMOKE,
		layers = {
			{ -- dark backdrop
				count = 9,
				color = DARK,
				tint = 0.3,
				size = { { at = 0, value = 0.9 }, { at = 0.3, value = 2.2 }, { at = 1, value = 3.4 } },
				transparency = { { at = 0, value = 0.65 }, { at = 0.4, value = 0.8 }, { at = 1, value = 1 } },
				life = NumberRange.new(0.3, 0.42),
				speed = NumberRange.new(8, 20),
				spread = Vector2.new(8, 180),
				drag = 6,
				rise = 0.5,
				zOffset = -0.4,
			},
			{ -- core: dense, right under the foot, and gone first
				count = 5,
				color = PALE,
				tint = 0.15,
				size = { { at = 0, value = 1 }, { at = 0.4, value = 2.2 }, { at = 1, value = 2.6 } },
				transparency = { { at = 0, value = 0.25 }, { at = 0.4, value = 0.6 }, { at = 1, value = 1 } },
				life = NumberRange.new(0.15, 0.22),
				speed = NumberRange.new(0, 2),
				spread = Vector2.new(8, 180),
				drag = 5,
				rise = 1,
				zOffset = 0.2,
			},
			{ -- form, contact and tail: it runs along the ground
				count = 20,
				color = PALE,
				tint = 0.35,
				size = { { at = 0, value = 0.7 }, { at = 0.3, value = 1.8 }, { at = 1, value = 3 } },
				transparency = { { at = 0, value = 0.2 }, { at = 0.35, value = 0.5 }, { at = 1, value = 1 } },
				life = NumberRange.new(0.32, 0.5),
				speed = NumberRange.new(14, 28),
				spread = Vector2.new(8, 180),
				drag = 6,
				rise = 1.5,
				zOffset = 0.1,
			},
			{ -- debris
				count = 8,
				color = DARK,
				tint = 0.6,
				size = { { at = 0, value = 0.3 }, { at = 1, value = 0.2 } },
				transparency = { { at = 0, value = 0 }, { at = 0.7, value = 0.1 }, { at = 1, value = 1 } },
				life = NumberRange.new(0.25, 0.42),
				speed = NumberRange.new(10, 18),
				spread = Vector2.new(50, 180),
				drag = 0,
				rise = -45,
				zOffset = 0.2,
			},
		},
	},
}
