--!strict
-- Character animation asset ids. The owner of the game must own them (group: A6 Atelier).

-- The game has no walking, so the walk slot plays the run too. Animate blends the two by speed.
local RUN = "rbxassetid://90331101773130"

-- Each key is a folder of the character's Animate script; folders not listed keep Roblox's animations.
local slots: { [string]: string } = {
	idle = "rbxassetid://102393915076675",
	walk = RUN,
	run = RUN,
}

return {
	slots = slots,

	-- Played over the idle while the sword is drawn and the character stands still
	swordIdle = {
		id = "rbxassetid://115307346710529",
		priority = "Movement", -- an Enum.AnimationPriority name; above the idle, so the two do not mix
		fadeTime = 0.2, -- seconds
	},

	-- Steps played over the sword idle while a standing character is turned; legs and hips only. Rules: TurnStepLogic
	swordTurn = {
		left = "rbxassetid://131493643575699",
		right = "rbxassetid://76202998550567",
		priority = "Action", -- over the sword idle, which is Movement
		fadeTime = 0.12, -- seconds
		authoredRate = 150, -- degrees a second the clips are made for
		startRate = 30, -- a slower turn starts no step
		stopRate = 15, -- and a step goes on until the turn is slower than this
		minSpeed = 0.4, -- limits of the playback speed
		maxSpeed = 2.2,
		smoothTime = 0.05, -- seconds the measured turn rate is averaged over
	},

	-- Played over the run while the sword is drawn and the character moves: an animation graph that blends four running
	-- clips by direction. assets/animation/SwordMovementGraph.luau builds it.
	swordMove = {
		id = "rbxassetid://126124271846658",
		priority = "Movement",
		fadeTime = 0.2, -- seconds
		blendTime = 0.15, -- seconds to change from one direction to the next
		-- Seconds of each clip in the graph, which the graph itself does not report
		lengths = { run = 24 / 30, back = 22 / 30, left = 24 / 30, right = 24 / 30 },
		-- At referenceSpeed with legs of referenceHipHeight, the clips play at referenceRate, as Animate's run does
		referenceSpeed = 16, -- studs per second
		referenceRate = 1.25,
		referenceHipHeight = 2, -- studs
	},

	-- The draw and sheathe clips (ids and times are in Config/Sword), played on the right arm over everything else
	swordSwap = {
		priority = "Action",
		fadeInTime = 0.1, -- seconds for the clip to take over the arm
		fadeOutTime = 4 / 30, -- it lets go over this long, ending with the clip
		bodyFadeTime = 0.4, -- the idle or run changes to or from the sword's over this long
	},

	-- Played once over the start and the end of a clicked run, outside combat
	runTransition = {
		start = "rbxassetid://137595450550723", -- 0.7 s: three steps
		stop = "rbxassetid://135485655547701", -- 1.03 s: two steps and a skid; markers SkidStart and SkidEnd
		priority = "Movement", -- over Animate's run and idle
		-- With the sword drawn. The same steps, whole body too
		startDrawn = "rbxassetid://96454714017659", -- 0.7 s
		stopDrawn = "rbxassetid://73313771679552", -- 1.03 s; markers SkidStart and SkidEnd
		drawnPriority = "Action", -- over the sword idle and run, which are Movement
		fadeTime = 0.1, -- seconds
	},

	-- studs per second; with the sword drawn, faster than this plays the run, not the idle (as in Animate)
	swordMovingSpeed = 0.75,
}
