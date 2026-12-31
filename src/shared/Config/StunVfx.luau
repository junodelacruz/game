--!strict
-- The star that circles the head of a stunned player or enemy. Distances in studs, times in seconds, angles in degrees.
-- StunStarsShape has the shapes over time, StunStarsView draws them. See docs/systems/hit-reactions.md.

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.fromRGB(255, 252, 235)
local GOLD = Color3.fromRGB(255, 205, 80)

return {
	maxDistance = 120, -- from the camera; nothing is shown further away

	height = 1.4, -- of the circle's middle above the middle of the head
	radius = 1.1, -- of the circle
	-- The circle leans towards the camera, near side down, by this much. The combat camera is nearly level, and a flat
	-- circle would look like a line to it
	tilt = 40,
	turns = 1.1, -- of the circle each second
	spin = 260, -- of the star, degrees each second

	growTime = 0.1, -- the star opens at the start
	tearTime = 0.18, -- and break apart at the end, inside the stun's own time

	-- Five spikes. size is from the middle to a tip, width is a spike's at its foot
	form = {
		size = 0.55,
		width = 0.36,
		look = { color = GOLD, transparency = 0, glow = 0.6, brightness = 1.6, zOffset = 0.5 },
	},
	-- The black star behind, this much bigger
	backdrop = {
		scale = 1.4,
		look = { color = BLACK, transparency = 0.45, glow = 0, zOffset = -0.2 },
	},
	core = {
		size = 0.22,
		width = 0.11,
		look = { color = WHITE, transparency = 0, glow = 1, brightness = 3, zOffset = 0.9 },
	},
	-- The line the star leaves along the circle, thinning to nothing, with a black copy behind it
	trail = {
		span = 210, -- degrees of the circle
		pieces = 10,
		width = 0.14,
		backdropScale = 2.4,
		look = { color = WHITE, transparency = 0.2, glow = 1, brightness = 2, zOffset = 0.3 },
		backdrop = { color = BLACK, transparency = 0.65, glow = 0, zOffset = -0.25 },
	},

	light = { color = GOLD, brightness = 0.6, range = 6 },
}
