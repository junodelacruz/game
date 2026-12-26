--!strict
-- Rules for replacing the default animations. Takes plain values, so it runs under Lune as well as Roblox.

export type Slot = { AnimationId: string }

local AnimationLogic = {}

-- The default Animate script keeps its animations in Animate > <folder>, for example Animate > run.
-- Returns the wanted id, or nil when the instance should be left alone.
function AnimationLogic.wantedId(
	ids: { [string]: string },
	className: string,
	folderName: string,
	scriptName: string
): string?
	if className ~= "Animation" or scriptName ~= "Animate" then
		return nil
	end
	return ids[folderName]
end

-- Points the slot at the wanted animation. Returns true if it had to change.
function AnimationLogic.apply(slot: Slot, id: string): boolean
	if slot.AnimationId == id then
		return false
	end
	slot.AnimationId = id
	return true
end

return AnimationLogic
