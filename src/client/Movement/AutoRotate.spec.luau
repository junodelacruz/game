--!strict
local AutoRotate = require("./AutoRotate")

return {
	["one holder turns it off and gives it back"] = function()
		local humanoid = { AutoRotate = true }
		AutoRotate.hold(humanoid, "combat")
		assert(not humanoid.AutoRotate, "still on")
		AutoRotate.release(humanoid, "combat")
		assert(humanoid.AutoRotate, "stuck off")
	end,

	-- The bug: a conversation started while the combat facing held it, and was left after the facing let go
	["a conversation over combat facing does not leave it stuck off"] = function()
		local humanoid = { AutoRotate = true }
		AutoRotate.hold(humanoid, "combat")
		AutoRotate.hold(humanoid, "dialogue")
		AutoRotate.release(humanoid, "combat")
		assert(not humanoid.AutoRotate, "the conversation still holds it")
		AutoRotate.release(humanoid, "dialogue")
		assert(humanoid.AutoRotate, "stuck off")
		-- Back in combat, then unlocked
		AutoRotate.hold(humanoid, "combat")
		AutoRotate.release(humanoid, "combat")
		assert(humanoid.AutoRotate, "stuck off")
	end,

	["holding twice needs one release, and a stray release does nothing"] = function()
		local humanoid = { AutoRotate = true }
		AutoRotate.hold(humanoid, "combat")
		AutoRotate.hold(humanoid, "combat")
		AutoRotate.release(humanoid, "dialogue")
		assert(not humanoid.AutoRotate, "still on")
		AutoRotate.release(humanoid, "combat")
		assert(humanoid.AutoRotate, "stuck off")
	end,

	["what it was before comes back"] = function()
		local humanoid = { AutoRotate = false }
		AutoRotate.hold(humanoid, "combat")
		AutoRotate.release(humanoid, "combat")
		assert(not humanoid.AutoRotate, "still on")
	end,
}
