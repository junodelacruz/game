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

	-- The health bar and damage numbers each client draws
	display = {
		height = 4, -- studs above the root part
		maxDistance = 80, -- studs
		barSize = { width = 90, height = 10 }, -- pixels
		fillColor = Color3.fromRGB(220, 60, 60),
		backColor = Color3.fromRGB(30, 30, 30),
		numberColor = Color3.fromRGB(255, 235, 120),
		numberSize = 24, -- pixels
		numberRise = 2, -- studs a damage number floats up
		numberTime = 0.7, -- seconds it lasts
	},
}
