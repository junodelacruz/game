--!strict
-- What may interrupt what, and how long an early button press is remembered. Times in seconds.
-- See docs/systems/combat-actions.md.

return {
	-- For each thing the character can be doing, what may start now and cut it short. move is the movement keys ending
	-- a swing's return to the idle. A press that may not start yet waits, for as long as buffer says. Other rules,
	-- such as the combo's timing and the roll's cooldown, still apply on top.
	cancels = {
		idle = { attack = true, dodge = true, guard = true, move = true },
		windup = { attack = false, dodge = true, guard = false, move = false }, -- a swing before its hit
		strike = { attack = false, dodge = true, guard = false, move = false }, -- from the hit until the swing can be left
		recovery = { attack = true, dodge = true, guard = true, move = true }, -- returning to the idle
		-- Holding the attack button. A dodge or a new press of the guard key gives the charge up.
		charge = { attack = false, dodge = true, guard = true, move = false },
		roll = { attack = false, dodge = false, guard = false, move = false },
		guard = { attack = true, dodge = true, guard = false, move = false },
		-- Stunned: a broken guard, a full stagger meter or a heavy hit
		stagger = { attack = false, dodge = false, guard = false, move = false },
	},

	-- How long a press is remembered. Only one is, the latest.
	buffer = {
		-- Long enough that a click made at the start of a swing or a roll still counts when it ends
		attack = 0.6,
		-- Long enough that a press made during a roll rolls again after it (Config/Dodge duration and gap)
		dodge = 0.55,
		-- A key still held raises the guard whenever it can, so this only matters for a tap
		guard = 0.2,
	},
}
