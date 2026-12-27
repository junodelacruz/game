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
