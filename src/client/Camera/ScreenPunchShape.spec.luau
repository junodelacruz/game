--!strict
local ScreenPunchShape = require("./ScreenPunchShape")
local punches = require("../../shared/Config/ScreenPunch")
local shakes = require("../../shared/Config/CameraShake")

local PUNCH = { attack = 0.05, life = 0.5, fov = -8, swings = 4, blur = 10, saturation = -0.5, contrast = 0.2 }

return {
	["it starts and ends without a jump"] = function()
		for _, time in { -1, 0, 0.5, 2 } do
			assert(ScreenPunchShape.strength(PUNCH, time) == 0, `shows at {time}`)
			assert(ScreenPunchShape.fov(PUNCH, time) == 0, `field of view is off at {time}`)
		end
	end,
	["it is full at the end of the attack, then dies out"] = function()
		assert(math.abs(ScreenPunchShape.strength(PUNCH, 0.05) - 1) < 1e-9, "not full")
		assert(math.abs(ScreenPunchShape.fov(PUNCH, 0.05) + 8) < 1e-9, "not the whole kick")
		assert(ScreenPunchShape.strength(PUNCH, 0.3) < ScreenPunchShape.strength(PUNCH, 0.1), "grows")
	end,
	["the field of view wobbles past where it started, never past the kick"] = function()
		local other = false
		for step = 0, 100 do
			local fov = ScreenPunchShape.fov(PUNCH, step / 200)
			assert(math.abs(fov) <= 8, "past the kick")
			other = other or fov > 0.5
		end
		assert(other, "no wobble")
	end,
	["a parry is stronger than a block"] = function()
		local block, parry = punches.block, punches.parry
		assert(math.abs(parry.fov) > math.abs(block.fov) and parry.blur > block.blur, "weak warp")
		assert(parry.life > block.life, "short")
		assert(math.abs(shakes.named.parry.pitch) > math.abs(shakes.named.block.pitch), "weak shake")
	end,
	["every punch has a shake of the same name"] = function()
		for name, punch in punches do
			assert(shakes.named[name], `no shake for {name}`)
			assert(punch.attack < punch.life, `{name} never dies out`)
		end
	end,
}
