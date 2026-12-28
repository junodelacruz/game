--!strict
local AnimationLogic = require("./AnimationLogic")
local Config = require("../../shared/Config/Animation")

local IDS = { idle = "rbxassetid://1", run = "rbxassetid://2" }
local ID = "rbxassetid://1"

return {
	["wantedId: each configured folder gets its own animation"] = function()
		assert(AnimationLogic.wantedId(IDS, "Animation", "idle", "Animate") == IDS.idle, "idle")
		assert(AnimationLogic.wantedId(IDS, "Animation", "run", "Animate") == IDS.run, "run")
	end,
	["wantedId: other animations are left alone"] = function()
		assert(AnimationLogic.wantedId(IDS, "Animation", "jump", "Animate") == nil, "jump")
		assert(AnimationLogic.wantedId(IDS, "Animation", "idle", "Tool") == nil, "another script")
		assert(AnimationLogic.wantedId(IDS, "StringValue", "idle", "Animate") == nil, "not an animation")
	end,
	["config: idle, walk and run are set to asset ids"] = function()
		for _, folder in { "idle", "walk", "run" } do
			local id = Config.slots[folder]
			assert(id and string.match(id, "^rbxassetid://%d+$"), folder)
		end
	end,
	["config: walking plays the run, as the game has no walk"] = function()
		assert(Config.slots.walk == Config.slots.run, "walk and run differ")
		assert(Config.slots.run ~= Config.slots.idle, "run is the idle")
	end,
	["apply: replaces another animation"] = function()
		local slot = { AnimationId = "http://www.roblox.com/asset/?id=507766388" }
		assert(AnimationLogic.apply(slot, ID), "should report a change")
		assert(slot.AnimationId == ID, slot.AnimationId)
	end,
	["apply: no change when already right"] = function()
		assert(not AnimationLogic.apply({ AnimationId = ID }, ID), "no change")
	end,
}
