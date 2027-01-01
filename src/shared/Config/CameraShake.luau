--!strict
-- The shake of your own camera. attacks: when your attack hits, one for each attack of the combo. named: for a guard,
-- a stagger and the finisher, each with the warp of the same name in Config/ScreenPunch. Angles are in degrees, times in
-- seconds. The first push goes the way the sword goes: positive pitch is up, yaw is left and roll is counterclockwise.

return {
	attacks = {
		{ pitch = -0.35, yaw = 0.45, roll = 0.3, life = 0.2 },
		{ pitch = 0.1, yaw = -0.55, roll = -0.3, life = 0.2 },
		{ pitch = 0.45, yaw = 0.35, roll = 0.3, life = 0.2 },
		{ pitch = 1, yaw = -0.4, roll = -0.6, life = 0.35 },
	},
	named = {
		block = { pitch = 0.5, yaw = -0.35, roll = -0.3, life = 0.22 },
		parry = { pitch = 1.4, yaw = 1, roll = 1.2, life = 0.4 },
		stagger = { pitch = -2, yaw = 1.4, roll = -2, life = 0.55 },
		finisher = { pitch = 3.2, yaw = -2.2, roll = -3.2, life = 0.75 },
		finisherPull = { pitch = -1.6, yaw = 1.2, roll = 1.4, life = 0.45 },
	},
	frequency = 13, -- swings per second
}
