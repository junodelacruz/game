--!strict
-- What a hit passes through on its way from the attacker to the target. See docs/systems/attack.md.
local Enemy = require("./Enemy")

return {
	-- Models with one of these tags never block. Player characters and damage targets do not either.
	passableTags = { Enemy.tag },

	invisibleFrom = 1, -- parts with at least this Transparency do not block, even when solid
	-- Behind this many invisible parts the line counts as blocked, which keeps the number of rays limited
	maxInvisibleParts = 10,
}
