--!strict
-- The HUD: the tags and attributes a UI element built in Studio needs to be wired up, and the look of the plain
-- placeholders shown until there is one. See docs/systems/hud.md.

return {
	-- One per widget, on the GuiObject that is shown and hidden
	widgets = {
		health = "HudHealth",
		stamina = "HudStamina",
		stagger = "HudStagger",
		dash = "HudDash",
		combat = "HudCombat",
	},
	-- Inside a widget, or on the widget's own element
	fillTag = "HudFill",
	textTag = "HudText",

	dialogue = {
		box = "HudDialogue",
		title = "HudDialogueTitle",
		body = "HudDialogueBody",
		primary = "HudDialoguePrimary",
		secondary = "HudDialogueSecondary",
	},

	attributes = {
		share = "HudShare", -- set by the HUD on a widget: 0 to 1
		fullSize = "HudFullSize", -- set by the HUD on a fill: the size it was built with
		state = "HudState", -- set by the HUD on a widget: a word, see docs/systems/hud.md
		always = "HudAlways", -- set in Studio: true keeps the widget visible
		fillAxis = "HudFillAxis", -- set in Studio on a fill: "Y" for a bar that fills upwards, else "X"
	},

	-- Colors are red, green, blue; fromBottom is pixels up from the bottom of the screen
	placeholder = {
		stamina = { width = 220, height = 5, fromBottom = 110, color = { 120, 200, 110 } },
		stagger = {
			width = 220,
			height = 8,
			fromBottom = 96,
			color = { 230, 230, 230 },
			brokenColor = { 220, 80, 60 },
		},
		dash = { width = 220, textSize = 20, barHeight = 4, fromBottom = 120, color = { 255, 255, 255 } },
		-- Studio only: a testing aid, on the left
		combat = { width = 280, textSize = 22, color = { 230, 50, 50 } },
	},
}
