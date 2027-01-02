--!strict
local HudLogic = require("./HudLogic")

local tests = {}

tests["share stays between 0 and 1"] = function()
	assert(HudLogic.share(50, 100) == 0.5, "share stays between 0 and 1")
	assert(HudLogic.share(-5, 100) == 0, "share stays between 0 and 1")
	assert(HudLogic.share(150, 100) == 1, "share stays between 0 and 1")
	assert(HudLogic.share(1, 0) == 0, "share stays between 0 and 1")
end

tests["health shows only while hurt"] = function()
	assert(not HudLogic.health(100, 100).visible, "health shows only while hurt")
	local hurt = HudLogic.health(0.4, 100)
	assert(hurt.visible and hurt.state == "hurt" and hurt.text == "1", "health shows only while hurt")
	assert(HudLogic.health(0, 100).state == "dead", "health shows only while hurt")
	assert(HudLogic.health(nil, nil).state == "none", "health shows only while hurt")
end

tests["stamina shows only while not full"] = function()
	assert(not HudLogic.stamina(100, 100).visible, "stamina shows only while not full")
	local spent = HudLogic.stamina(75, 100)
	assert(spent.visible and spent.share == 0.75 and spent.state == "spent", "stamina shows only while not full")
end

tests["stagger shows in combat while filling or broken"] = function()
	assert(not HudLogic.stagger(true, nil, nil, 10, 100, 3).visible, "stagger shows in combat while filling or broken")
	assert(not HudLogic.stagger(true, 0, nil, 10, 100, 3).visible, "stagger shows in combat while filling or broken")
	assert(not HudLogic.stagger(false, 40, nil, 10, 100, 3).visible, "stagger shows in combat while filling or broken")
	local filling = HudLogic.stagger(true, 40, nil, 10, 100, 3)
	assert(
		filling.visible and filling.share == 0.4 and filling.state == "filling",
		"stagger shows in combat while filling or broken"
	)
	local broken = HudLogic.stagger(true, 0, 8, 10, 100, 3)
	assert(broken.visible and broken.state == "broken", "stagger shows in combat while filling or broken")
	assert(HudLogic.stagger(true, 0, 7, 10, 100, 3).state == "empty", "stagger shows in combat while filling or broken")
end

tests["dash is cooldown, ready or idle"] = function()
	local cooling = HudLogic.dash(3, false, 6, "Dash swing 3.0")
	assert(cooling.visible and cooling.share == 0.5 and cooling.state == "cooldown", "dash is cooldown, ready or idle")
	assert(HudLogic.dash(0, true, 6, "Dash swing ready").state == "ready", "dash is cooldown, ready or idle")
	local idle = HudLogic.dash(0, false, 6, nil)
	assert(not idle.visible and idle.text == "", "dash is cooldown, ready or idle")
end

tests["combat shows the countdown while leaving"] = function()
	assert(not HudLogic.combat(nil, nil, 10, 3).visible, "combat shows the countdown while leaving")
	assert(HudLogic.combat("IN COMBAT", nil, 10, 3).state == "combat", "combat shows the countdown while leaving")
	local leaving = HudLogic.combat("LEAVING COMBAT - 2", 11.5, 10, 3)
	assert(leaving.state == "leaving" and leaving.share == 0.5, "combat shows the countdown while leaving")
end

tests["a fill keeps its other axis"] = function()
	local a, b, c, d = HudLogic.fillSize(0.5, nil, 1, -10, 0, 8)
	assert(a == 0.5 and b == -5 and c == 0 and d == 8, "a fill keeps its other axis")
	local e, f, g, h = HudLogic.fillSize(0.5, "Y", 0, 8, 1, 20)
	assert(e == 0 and f == 8 and g == 0.5 and h == 10, "a fill keeps its other axis")
end

return tests
