--!strict
-- What the draw key does. Plain values only, so it can be tested without Roblox.

local SwordInputLogic = {}

-- The value to send with SetDrawn, or nil to send nothing.
-- drawn is the character's attribute: not a boolean means there is no character or no sword yet.
function SwordInputLogic.request(drawn: unknown, typing: boolean, inDialogue: boolean): boolean?
	if typing or inDialogue or type(drawn) ~= "boolean" then
		return nil
	end
	return not drawn
end

return SwordInputLogic
