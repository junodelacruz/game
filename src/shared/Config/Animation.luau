--!strict
-- Character animation asset ids. The owner of the game must own them (group: A6 Atelier).

-- The game has no walking, so the walk slot plays the run too. Animate blends the two by speed.
local RUN = "rbxassetid://85083067869174"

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
	},

	-- Steps played over the sword idle while a standing character is turned; legs and hips only. Rules: TurnStepLogic
	swordTurn = {
		left = "rbxassetid://113546089253608",
		right = "rbxassetid://121012431043028",
		priority = "Action", -- over the sword idle, which is Movement
		fadeTime = 0.12, -- seconds
		authoredRate = 150, -- degrees a second the clips are made for
		startRate = 30, -- a slower turn starts no step
		stopRate = 15, -- and a step goes on until the turn is slower than this
		minSpeed = 0.7, -- limits of the playback speed
		maxSpeed = 2.2,
		smoothTime = 0.05, -- seconds the measured turn rate is averaged over
	},

	-- Played over the run while the sword is drawn and the character moves: an animation graph that blends four running
	-- clips by direction. assets/animation/SwordMovementGraph.luau builds it.
	swordMove = {
		id = "rbxassetid://97314082294157",
		priority = "Movement",
		fadeTime = 0.2, -- seconds
		blendTime = 0.15, -- seconds to change from one direction to the next
		-- Seconds of each clip in the graph, which the graph itself does not report
		lengths = { run = 28 / 30, back = 22 / 30, left = 24 / 30, right = 24 / 30 },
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
		start = "rbxassetid://123784559401484", -- 0.3 s
		stop = "rbxassetid://117199390174125", -- 0.5 s; markers SkidStart and SkidEnd
		priority = "Movement", -- over Animate's run and idle
		-- With the sword drawn. They move only the hips and legs, so the sword idle and run keep the arms and body.
		startDrawn = "rbxassetid://131929114208138", -- 0.3 s
		stopDrawn = "rbxassetid://92777421797526", -- 0.5 s; markers SkidStart and SkidEnd
		drawnPriority = "Action", -- over the sword idle and run, which are Movement
		fadeTime = 0.1, -- seconds
	},

	-- studs per second; with the sword drawn, faster than this plays the run, not the idle (as in Animate)
	swordMovingSpeed = 0.75,
}
