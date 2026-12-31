--!strict
-- What everything that attacks can damage has in common. Set by the server, read by clients.

return {
	tag = "Damageable", -- put on the model by DamageTargets; never add it in Studio

	-- Attributes on the model
	healthAttribute = "TargetHealth",
	maxHealthAttribute = "TargetMaxHealth",
}
