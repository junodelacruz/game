--!strict
-- Character animation asset ids. The owner of the game must own them (group: A6 Atelier).
-- Each key is a folder of the character's Animate script; folders not listed keep Roblox's animations.

-- The game has no walking, so the walk slot plays the run too. Animate blends the two by speed.
local RUN = "rbxassetid://129223528821098"

local slots: { [string]: string } = {
	idle = "rbxassetid://111431297602380",
	walk = RUN,
	run = RUN,
}

return slots
