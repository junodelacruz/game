--!strict
-- Example NPC with placeholder text. See docs/systems/npc-dialogue.md.
local Types = require("../../Dialogue/Types")

local Guide: Types.NpcDefinition = {
	id = "Guide",
	displayName = "Guide",
	start = "greeting",
	conversations = {
		greeting = {
			lines = {
				{ text = "Placeholder line one." },
				{ text = "Placeholder line two." },
				{ text = "Placeholder line three." },
			},
		},
	},
}

return Guide
