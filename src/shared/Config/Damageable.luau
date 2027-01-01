--!strict
-- What everything that attacks can damage has in common. The server sets the tag and attributes, clients read
-- them. See docs/systems/attack.md.

return {
	tag = "Damageable", -- put on the model by DamageTargets; never add it in Studio

	-- Attributes on the model
	healthAttribute = "TargetHealth",
	maxHealthAttribute = "TargetMaxHealth",

	-- The health bar and damage numbers each client draws
	display = {
		height = 4, -- studs above the root part
		maxDistance = 80, -- studs
		barSize = { width = 90, height = 10 }, -- pixels
		fillColor = Color3.fromRGB(220, 60, 60),
		backColor = Color3.fromRGB(30, 30, 30),
		-- An enemy's stagger meter, under its health while it is not empty
		staggerColor = Color3.fromRGB(230, 230, 230),
		staggerBarHeight = 4, -- pixels
		staggerBarDrop = 0.45, -- studs under the health bar
		numberColor = Color3.fromRGB(255, 235, 120),
		numberSize = 24, -- pixels
		numberRise = 2, -- studs a damage number floats up
		numberTime = 0.7, -- seconds it lasts
	},
}
