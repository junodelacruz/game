--!strict
-- The warp of the picture on a blow that matters: the field of view kicks and wobbles, the picture blurs and loses
-- color. ScreenPunchShape has it over time, Camera/ScreenPunch shows it. The camera's turning is Config/CameraShake.
--
-- fov is the kick in degrees (negative pushes in), swings is how many times a second it wobbles after, blur is the
-- size of a BlurEffect, saturation and contrast are those of a ColorCorrectionEffect (there is no brightness, so that
-- nothing flashes). attack is how long the kick takes to get to full, life the whole of it, in seconds.

export type Punch = {
	attack: number,
	life: number,
	fov: number,
	swings: number,
	blur: number,
	saturation: number,
	contrast: number,
}

local punches: { [string]: Punch } = {
	block = { attack = 0.03, life = 0.18, fov = -1.5, swings = 5, blur = 0, saturation = -0.15, contrast = 0.05 },
	parry = { attack = 0.04, life = 0.45, fov = -7, swings = 5, blur = 10, saturation = -0.5, contrast = 0.2 },
	stagger = { attack = 0.05, life = 0.6, fov = 8, swings = 3.5, blur = 14, saturation = -0.7, contrast = 0.15 },
	finisher = { attack = 0.05, life = 0.8, fov = -12, swings = 4, blur = 18, saturation = -0.4, contrast = 0.2 },
	finisherPull = { attack = 0.05, life = 0.5, fov = 6, swings = 4, blur = 8, saturation = -0.25, contrast = 0.1 },
}

return punches
