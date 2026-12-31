--!strict
-- The stars that circle the head of a stunned player or enemy. Distances in studs, times in seconds, angles in degrees.
-- StunStarsShape has the shapes over time, StunStarsView draws them. See docs/systems/hit-reactions.md.

local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.fromRGB(255, 252, 235)
local GOLD = Color3.fromRGB(255, 205, 80)

return {
	maxDistance = 120, -- from the camera; nothing is shown further away

	stars = 4,
	height = 1.1, -- of the circle above the middle of the head
	radius = 1.25, -- of the circle
	turns = 0.9, -- of the circle each second
	spin = 120, -- of each star, degrees each second
	bob = 0.14, -- how far the stars rise and fall, once per turn

	growTime = 0.1, -- the stars open at the start
	tearTime = 0.18, -- and break apart at the end, inside the stun's own time

	-- Five spikes each. size is from the middle to a tip, width is a spike's at its foot
	form = {
		size = 0.42,
		width = 0.27,
		look = { color = GOLD, transparency = 0, glow = 0.6, brightness = 1.6, zOffset = 0.5 },
	},
	-- The black star behind, this much bigger
	backdrop = {
		scale = 1.45,
		look = { color = BLACK, transparency = 0.45, glow = 0, zOffset = -0.2 },
	},
	core = {
		size = 0.17,
		width = 0.09,
		look = { color = WHITE, transparency = 0, glow = 1, brightness = 3, zOffset = 0.9 },
	},
	-- The streak each star leaves along the circle
	trail = {
		span = 55, -- degrees of the circle
		width = 0.09,
		look = { color = WHITE, transparency = 0.45, glow = 1, brightness = 1.5, zOffset = 0.2 },
	},
	-- Small glints between the stars, which come and go
	specks = {
		size = 0.14,
		width = 0.06,
		twinkles = 3, -- each second
		scatter = 0.25, -- above and below the circle
		look = { color = WHITE, transparency = 0, glow = 1, brightness = 2, zOffset = 0.4 },
	},

	light = { color = GOLD, brightness = 0.6, range = 6 },
}
