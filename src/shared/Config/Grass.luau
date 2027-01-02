--!strict
-- Mesh grass that sways in the wind and bends away from the player. Angles are in degrees, distances in studs,
-- times in seconds.

return {
	tag = "SwayGrass", -- on each grass clump, a BasePart
	radius = 90, -- only clumps this close to the camera's focus move
	windDirection = { x = 1, z = 0.35 },
	swayAngle = 9, -- how far a clump leans to each side
	leanAngle = 5, -- the constant lean downwind
	speed = 1.9, -- radians of the wave per second
	waveLength = 22, -- distance between two gusts
	pushRadius = 4, -- clumps this close to the player bend away
	pushAngle = 40, -- the bend right at the player's feet
}
