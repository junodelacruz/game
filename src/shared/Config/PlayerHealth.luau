--!strict
-- Player health and healing. See docs/systems/player-health.md.

return {
	maxHealth = 100,
	healPerSecond = 0.01, -- share of max health healed each second out of combat
	healInterval = 1, -- seconds between heals
}
