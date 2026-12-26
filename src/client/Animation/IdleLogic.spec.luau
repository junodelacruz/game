--!strict
local IdleLogic = require("./IdleLogic")

local ID = "rbxassetid://1"

return {
	["isIdleSlot: an animation in Animate > idle"] = function()
		assert(IdleLogic.isIdleSlot("Animation", "idle", "Animate"))
	end,
	["isIdleSlot: other animations are left alone"] = function()
		assert(not IdleLogic.isIdleSlot("Animation", "walk", "Animate"), "walk")
		assert(not IdleLogic.isIdleSlot("Animation", "idle", "Tool"), "another script")
		assert(not IdleLogic.isIdleSlot("StringValue", "idle", "Animate"), "not an animation")
	end,
	["apply: replaces another animation"] = function()
		local slot = { AnimationId = "http://www.roblox.com/asset/?id=507766388" }
		assert(IdleLogic.apply(slot, ID), "should report a change")
		assert(slot.AnimationId == ID, slot.AnimationId)
	end,
	["apply: every idle slot gets the same animation"] = function()
		local slots = { { AnimationId = "a" }, { AnimationId = "b" } }
		for _, slot in slots do
			IdleLogic.apply(slot, ID)
		end
		assert(slots[1].AnimationId == ID and slots[2].AnimationId == ID, "both slots")
	end,
	["apply: no change when already right"] = function()
		assert(not IdleLogic.apply({ AnimationId = ID }, ID), "no change")
	end,
}
