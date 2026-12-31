local StunStarsShape = require("./StunStarsShape")

return {
	["the stars are spread evenly round the circle and turn"] = function()
		local first = StunStarsShape.angle(1, 4, 0, 1)
		assert(math.abs(StunStarsShape.angle(2, 4, 0, 1) - first - math.pi / 2) < 1e-9, "not evenly spread")
		assert(StunStarsShape.angle(1, 4, 0.5, 1) > first, "not turning")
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
	["a speck's size stays between nothing and whole"] = function()
		for step = 0, 60 do
			local size = StunStarsShape.twinkle(2, step / 30, 3)
			assert(size >= 0 and size <= 1, "out of range")
		end
	end,
}
