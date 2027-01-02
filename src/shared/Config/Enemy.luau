--!strict
-- Values shared by every enemy type. Each type's own values are in Config/Enemies.

return {
	tag = "Enemy", -- on a Model with a PrimaryPart in Workspace; where it stands is its home
	typeAttribute = "EnemyType", -- string on the model: the id of a type in EnemyRegistry

	-- false turns off the new attacks of issue #154 (other speeds, unblockable, undodgeable): the one-line switch back
	variedAttacks = true,
	-- false leaves only single swings: the one-line switch back from the combos of issue #161
	comboAttacks = true,
	-- false turns off the quick counter after a swing, and the time it cannot be flinched with it (issue #161)
	counterAttacks = true,
	-- false turns off strafing, backing off and waiting for openings (issue #164): it walks in and attacks as before
	footwork = true,
	-- Enemies stand and move with the player's drawn sword clips, played by every client; false brings back the server's
	-- plain run
	swordMovement = true,
	-- false leaves enemies without a guard of their own (issue #165)
	enemyGuard = true,
	-- false leaves enemies that never dodge
	enemyDodge = true,
	-- false makes the guard breaking attacks ordinary ones (issue #165)
	guardBreaks = true,

	-- Only one enemy at a time presses the attack on a player (issue #226); false lets them all attack at once
	takeTurns = true,
	turns = {
		attacks = { min = 2, max = 3 }, -- in one turn; a combo is one
		timeout = 8, -- seconds without an attack before the turn passes on
		nearRange = 16, -- studs; an enemy farther from its target gives way to one within this
	},

	updateInterval = 0.1, -- seconds between an enemy's decisions
	home = {
		arrivalRadius = 2, -- studs from home that count as being home
		returnTimeout = 15, -- seconds after turning back until it is teleported home
	},
	-- Number on the model: how many swings this body has started. It goes up at the start of each one.
	swingAttribute = "EnemySwing",
	-- The current swing, for clients to draw it. startedAt is in Workspace:GetServerTimeNow() time and is set exactly
	-- while swinging; the other two are set before it.
	swingStartedAtAttribute = "EnemySwingStartedAt",
	swingAttackAttribute = "EnemySwingAttack", -- which of the type's attacks
	swingHoldAttribute = "EnemySwingHold", -- seconds the raised pose is held
	swingWindUpAttribute = "EnemySwingWindUp", -- seconds from the start to the hit, without the hold

	-- How enemies find players: a meter from 0 to 1 per enemy. Each type's sight says how far and wide it sees.
	detection = {
		instant = false, -- true is the one-line switch back to noticing players at once
		suspiciousAt = 0.25, -- it stops and turns to look
		investigateAt = 0.6, -- it goes to see
		nearRate = 2.5, -- meter per second right in front of it: found in 0.4 s
		farRate = 0.4, -- at the far end of its sight: 2.5 s
		edgeShare = 0.5, -- share of the rate left at the side edge of the cone
		closeRate = 0.5, -- within closeRange but outside the cone: 2 s
		drainRate = 0.25, -- per second while it senses nothing
		loseTime = 4, -- seconds without seeing or hearing its target before it searches
		hearing = {
			runSpeed = 8, -- studs per second; players run at 20
			runRadius = 18,
			runRate = 0.35, -- per second
			fightRadius = 40,
			fightLevel = 0.7, -- a swing or a roll sends it to see
			cap = 0.8, -- hearing alone never finds anybody
			sampleTime = 0.2, -- between two measurements of how fast players move
			noiseTime = 0.25, -- how long a swing or a roll is heard; at least updateInterval
		},
		investigate = { lookTime = 3, timeout = 12 },
		search = { lookTime = 5, timeout = 15 },
		arrivalRadius = 4, -- studs from the place it goes to see that count as there
		lookTurnRate = 100, -- degrees per second while looking around
	},
	-- Numbers and text on the model, for clients to draw the meter
	detectionAttribute = "EnemyDetection",
	awarenessAttribute = "EnemyAwareness",

	-- Number on the model, 0 to 1: how full its stagger meter is
	staggerMeterAttribute = "EnemyStaggerMeter",
	circleStep = 3, -- studs ahead it walks to while circling, and looks for walls and ledges

	defeatedVisibleTime = 1, -- seconds a defeated enemy stays visible

	path = {
		minInterval = 0.5, -- seconds between two path computations of one enemy
		goalTolerance = 4, -- studs the target may move before its path is out of date
		agent = { AgentRadius = 2, AgentHeight = 5, AgentCanJump = false }, -- for PathfindingService:CreatePath
		waypointRadius = 2, -- flat studs that count as reaching a waypoint
		waypointHeight = 4, -- and the most it may be above or below the feet
	},

	-- It walks straight instead of along a path when all of this is clear
	direct = {
		width = 2, -- studs that must be free of walls
		height = 3, -- around the root part, so what is lower than its knees is left to the path or stepped on
		groundAhead = 12, -- how far ahead there must be ground to walk on
		groundSpacing = 2, -- how often that is checked
		maxDrop = 2, -- how much lower than expected the ground may be
	},

	turnResponsiveness = 40, -- how fast it turns while standing: AlignOrientation, 5 to 200

	clips = {
		fadeTime = 0.2, -- seconds between idle and run
		movingSpeed = 0.75, -- studs per second above which it runs
		attackPriority = "Action2", -- an Enum.AnimationPriority name; above idle and run
		attackFadeInTime = 0.05,
		attackFadeOutTime = 0.12,
		legsFadeTime = 0.1, -- between its run and the legs of an attack
		legsSpeed = 4, -- studs per second; slower than this, an attack's legs show before its lunge
		-- seconds a client's swing clip may differ from the server's clock before it is moved
		syncTolerance = 1 / 30,
	},
}
