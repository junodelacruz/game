--!strict
-- Values shared by every enemy type. Each type's own values are in Config/Enemies.

return {
	tag = "Enemy", -- on a Model with a PrimaryPart in Workspace; where it stands is its home
	typeAttribute = "EnemyType", -- string on the model: the id of a type in EnemyRegistry

	updateInterval = 0.1, -- seconds between an enemy's decisions
	arrivalRadius = 2, -- studs from home that count as being home
	defeatedVisibleTime = 1, -- seconds a defeated enemy stays visible

	path = {
		minInterval = 0.5, -- seconds between two path computations of one enemy
		goalTolerance = 4, -- studs the target may move before its path is out of date
	},
}
