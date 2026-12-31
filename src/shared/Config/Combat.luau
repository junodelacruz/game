--!strict
-- What may interrupt what, and how long an early button press is remembered. Times in seconds.
-- See docs/systems/combat-actions.md.

return {
	-- For each thing the character can be doing, what may start now and cut it short. move is the movement keys ending
	-- a swing's return to the idle. A press that may not start yet waits, for as long as buffer says. Other rules,
	-- such as the combo's timing and the roll's cooldown, still apply on top.
	cancels = {
		idle = { attack = true, dodge = true, move = true },
		windup = { attack = false, dodge = true, move = false }, -- a swing before its hit
		strike = { attack = false, dodge = true, move = false }, -- from the hit until the swing can be left
		recovery = { attack = true, dodge = true, move = true }, -- returning to the idle
		roll = { attack = false, dodge = false, move = false },
		-- Not used yet: guarding (#86) and being staggered
		guard = { attack = false, dodge = false, move = false },
		stagger = { attack = false, dodge = false, move = false },
	},

	-- How long a press is remembered. Only one is, the latest.
	buffer = {
		-- Long enough that a click made at the start of a swing or a roll still counts when it ends
		attack = 0.6,
		dodge = 0.2,
	},
}
