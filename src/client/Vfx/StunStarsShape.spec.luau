local StunStarsShape = require("./StunStarsShape")

return {
	["the star goes round as time passes"] = function()
		assert(StunStarsShape.angle(0, 1) == 0, "not at the start")
		assert(math.abs(StunStarsShape.angle(0.5, 1) - math.pi) < 1e-9, "not half way round")
	end,
	["the circle leans towards the camera, near side down, and keeps its size"] = function()
		for step = 0, 12 do
			local side, up, towards = StunStarsShape.orbit(step / 12 * math.pi * 2, 2, math.rad(40))
			assert(math.abs(math.sqrt(side * side + up * up + towards * towards) - 2) < 1e-9, "not a circle")
		end
		local _, up, towards = StunStarsShape.orbit(math.pi / 2, 2, math.rad(40))
		assert(up < 0 and towards > 0, "the near side is not down")
	end,
	["they open at the start and are whole during the stun"] = function()
		local size = StunStarsShape.life(0, 0.8, 0.1, 0.2)
		assert(size == 0, "already open")
		local whole, torn = StunStarsShape.life(0.4, 0.4, 0.1, 0.2)
		assert(whole == 1 and torn == 0, "not whole")
	end,
	["they break apart and are gone exactly at the end"] = function()
		local size, torn = StunStarsShape.life(0.7, 0.1, 0.1, 0.2)
		assert(size > 0 and size < 1 and torn > 0 and torn < 1, "not breaking apart")
		local gone = StunStarsShape.life(0.8, 0, 0.1, 0.2)
		assert(gone == 0, "still there")
		assert(StunStarsShape.life(2, -1, 0.1, 0.2) == 0, "there after the end")
	end,
}
