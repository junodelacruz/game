--!strict
-- Character animation asset ids. The owner of the game must own them (group: A6 Atelier).

-- The game has no walking, so the walk slot plays the run too. Animate blends the two by speed.
local RUN = "rbxassetid://129223528821098"

-- Each key is a folder of the character's Animate script; folders not listed keep Roblox's animations.
local slots: { [string]: string } = {
	idle = "rbxassetid://111431297602380",
	walk = RUN,
	run = RUN,
}

return {
	slots = slots,

	-- Played over the idle while the sword is drawn and the character stands still
	swordIdle = {
		id = "rbxassetid://80906515684501",
		priority = "Movement", -- an Enum.AnimationPriority name; above the idle, so the two do not mix
		fadeTime = 0.2, -- seconds
		movingSpeed = 0.75, -- studs per second; faster than this is running, as in Animate
	},
}
