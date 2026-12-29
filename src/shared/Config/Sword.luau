--!strict
-- The starter sword. The names are what the server creates or looks for, and what the client uses.

return {
	drawKey = "R", -- an Enum.KeyCode name
	drawCooldown = 0.25, -- seconds between draw or sheathe requests from one player

	-- The sword is a copy of the MeshPart with this tag in ServerStorage
	templateTag = "SwordTemplate",

	remotes = {
		folder = "SwordRemotes", -- in ReplicatedStorage
		setDrawn = "SetDrawn",
		setInDialogue = "SetInDialogue",
	},

	drawnAttribute = "SwordDrawn", -- boolean on the character

	style = "back", -- how this sword is carried: a key of styles

	-- Off until the clips are played (issue #46): every time below then counts as 0
	useClipTimes = false,

	-- The draw and sheathe clips of each carry style, shared by every weapon carried that way.
	-- length and swapTime are in seconds; at swapTime the sword moves between its place and the hand.
	styles = {
		back = {
			draw = { id = "rbxassetid://97318148938848", length = 0.6, swapTime = 7 / 30 },
			sheathe = { id = "rbxassetid://109228202963130", length = 0.7, swapTime = 14 / 30 },
		},
	},

	attachments = {
		-- on the sword
		grip = "GripAttachment",
		sheath = "SheathAttachment",
		-- on the character
		hand = "RightGripAttachment",
		back = "BodyBackAttachment",
	},
	handPart = "RightHand",
	backPart = "UpperTorso",
}
