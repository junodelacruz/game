--!strict
-- The shake of your own camera when your attack hits. One for each attack of the combo. Angles are in degrees, times in
-- seconds. The first push goes the way the sword goes: positive pitch is up, yaw is left and roll is counterclockwise.

return {
	attacks = {
		{ pitch = -0.35, yaw = 0.45, roll = 0.3, life = 0.2 },
		{ pitch = 0.1, yaw = -0.55, roll = -0.3, life = 0.2 },
		{ pitch = 0.45, yaw = 0.35, roll = 0.3, life = 0.2 },
		{ pitch = 1, yaw = -0.4, roll = -0.6, life = 0.35 },
	},
	frequency = 13, -- swings per second
}
