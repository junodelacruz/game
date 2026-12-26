--!strict
-- Rules for replacing the idle animation. Takes plain values, so it runs under Lune as well as Roblox.

export type Slot = { AnimationId: string }

local IdleLogic = {}

-- The default Animate script keeps its idle animations in Animate > idle
function IdleLogic.isIdleSlot(className: string, folderName: string, scriptName: string): boolean
	return className == "Animation" and folderName == "idle" and scriptName == "Animate"
end

-- Points the slot at the wanted animation. Returns true if it had to change.
function IdleLogic.apply(slot: Slot, idleId: string): boolean
	if slot.AnimationId == idleId then
		return false
	end
	slot.AnimationId = idleId
	return true
end

return IdleLogic
