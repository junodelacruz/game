--!strict
-- Training dummies: targets that show the damage they take. See docs/systems/attack.md.

return {
	tag = "TrainingDummy", -- on a Model with a PrimaryPart in Workspace

	maxHealth = 100,
	refillDelay = 3, -- seconds after the last hit until health is full again
	emptyRefillDelay = 1.5, -- the same, once health reaches 0

	-- Attributes on the model, set by the server
	healthAttribute = "DummyHealth",
	maxHealthAttribute = "DummyMaxHealth",
}
