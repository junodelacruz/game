--!strict
-- Shape of an enemy type's data. Types only, no logic.
-- Distances are in studs, angles in degrees, times in seconds.

-- One of an enemy's attacks
export type EnemyAttack = {
	clip: string,
	-- The clip's hips and legs, apart so that they can wait while it still runs at its target. Without it clip has no legs
	legs: string?,
	effect: number, -- the combo attack whose slash and swing sound it has
	slash: string?, -- a shape in AttackVfx.slash.named, in place of the effect's
	hitTime: number, -- when the clip hits, at normal speed
	windUp: number, -- from the start of the swing until it hits, without the random hold
	recovery: number, -- from the hit until the swing is over
	damage: number,
	hit: { range: number, halfAngle: number, maxHeight: number }, -- see HitShape
	lunge: number, -- the most it moves forward before the hit
	flinchable: boolean, -- a hit before the aim locks cancels it
	kind: ("unblockable" | "undodgeable")?, -- nil is a normal attack; see AttackKinds
	holdMax: number?, -- in place of swing.holdMax
	lockTime: number?, -- in place of swing.lockTime
	-- An undodgeable one also reaches a player this far away who began a roll at most catchTime before the blade
	catchRange: number?,
	catchTime: number?,
	-- For this long after the blade it still dashes after a player it caught, until their damage shows
	catchFollow: number?,
	breaksGuard: boolean?, -- a block of it breaks the player's guard
}

export type EnemyDefinition = {
	id: string, -- the value of the model's EnemyType attribute
	maxHealth: number,
	speed: number, -- studs per second
	leashDistance: number, -- farther from home than this, it gives up
	respawnDelay: number, -- from its defeat until it is back

	-- Both ways of noticing a player also need a clear line of sight
	sight: {
		range: number,
		halfAngle: number, -- each side of where it faces
		closeRange: number, -- notices on every side within this
	},

	-- What all its attacks share. The times before the hit count back from it.
	swing: {
		startDistance: number, -- starts a swing this close to its target
		holdMax: number, -- it holds the raised pose a random time, up to this
		pause: { min: number, max: number }, -- random, from the end of a swing until the next can start
		lockTime: number, -- before the hit it stops turning after its target
		lungeTime: number, -- before the hit it lunges
		strikeTime: number, -- before the hit the held clip goes on
		stopDistance: number, -- the lunge stops this far from its target
		lead: number?, -- a swing starts this long after it is decided, so clients hear of it in time
		lungeSettle: number?, -- the lunge is over this long before the hit
		-- The quick swing that answers a hit taken up to window after one of its own, which does not flinch it then
		counter: { attack: number, windUp: number, window: number }?,
		-- A swing that follows another in a combo
		followUp: {
			link: number, -- from the last hit until it starts
			windUp: number, -- in place of the attack's own
			holdMax: number,
			lunge: number, -- the most it moves, if the attack's own lunge is longer
		},
	},
	attacks: { EnemyAttack },
	combos: { { number } }, -- one is picked at random; each is the attacks to swing in order
	variedCombos: { { number } }?, -- in place of combos while Config/Enemy.variedAttacks is on

	-- How it circles and picks its moment; see server/Enemy/Footwork. Without it, it attacks as soon as it can
	footwork: {
		engageRange: number,
		radius: number,
		band: number,
		retreatRadius: number,
		retreatTime: number,
		waitRadius: number,
		speed: number,
		acceleration: number,
		switch: { min: number, max: number },
		patience: { min: number, max: number },
		stareChance: number,
		stareAfter: { min: number, max: number },
		stareTime: { min: number, max: number },
		stareBreakRange: number,
		stareAnswer: number,
		stareParryChance: number,
		whiff: { from: number, to: number },
		afterRoll: { from: number, to: number },
		heldGuard: number,
	}?,
	-- Its own guard; see server/Enemy/EnemyGuard. Without it, it never guards
	guard: {
		parryChance: number,
		blockChance: number,
		reaction: number,
		holdTime: number,
		cooldown: number,
		parryWindow: number,
		halfAngle: number,
		range: number,
		restAfterSwing: number,
		breakCooldown: number,
	}?,
	-- Its dodge; see server/Enemy/EnemyDodge. Without it, it never dodges
	dodge: {
		chance: number,
		range: number,
		halfAngle: number,
		reaction: number,
		duration: number,
		protect: number,
		cooldown: number,
		distance: number,
		backChance: number,
		startSpeed: number,
	}?,
	-- Its stagger meter; see server/Combat/StaggerMeter. Without it, blows never stagger it
	stagger: {
		max: number,
		hitCost: number,
		blockCost: number,
		parryRelief: number,
		parriedFill: number,
		chargedFill: number,
		drain: number,
		drainDelay: number,
		stunTime: number,
	}?,
	guardPunish: { { number } }?, -- in place of combos against a guard held too long

	flinch: {
		duration: number, -- how long a hit stops it
		immunity: number, -- after a flinch ends, no other for this long
	},

	animations: {
		idle: string,
		run: string,
	},
}

return {}
