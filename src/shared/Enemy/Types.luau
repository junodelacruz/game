--!strict
-- Shape of an enemy type's data. Types only, no logic.
-- Distances are in studs, angles in degrees, times in seconds.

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

	attack: {
		startDistance: number, -- starts a swing this close to its target
		hit: { range: number, halfAngle: number, maxHeight: number }, -- see HitShape
		windUp: number, -- from the start of the swing until it hits
		duration: number, -- the whole swing, wind-up included
		pause: number, -- from the end of a swing until the next can start
		damage: number,
	},

	animations: {
		idle: string,
		run: string,
		attack: { clip: string, hitTime: number }, -- when the clip hits, at normal speed
	},
}

return {}
