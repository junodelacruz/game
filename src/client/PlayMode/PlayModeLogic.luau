--!strict
-- What the camera and controls should be. Plain values only, so it can be tested without Roblox.

local PlayModeLogic = {}

export type Result = {
	camera: "topDown" | "combat" | "dialogue",
	clickToMove: boolean,
	wasd: boolean,
	npcs: boolean, -- can NPCs be talked to
}

-- desktop is false for touch and gamepad players, who keep the noncombat camera and controls
function PlayModeLogic.decide(inCombat: boolean, inConversation: boolean, desktop: boolean): Result
	local combat = inCombat and desktop
	return {
		camera = if inConversation then "dialogue" elseif combat then "combat" else "topDown",
		clickToMove = not combat and not inConversation,
		wasd = combat and not inConversation,
		npcs = not combat,
	}
end

return PlayModeLogic
