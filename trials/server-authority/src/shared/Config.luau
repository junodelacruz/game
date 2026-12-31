--!strict
-- Trial values. Times in seconds.
return {
	windUp = 0.6, -- swing start to the hit, like the Swordsman's quick slash plus some hold
	window = 0.25, -- how long a dodge protects; the shorter window the combat study wants
	cooldown = 1,
	cap = 0.15, -- the longest the server waits for a late dodge press
	period = 2.2, -- from one enemy swing to the next
	swings = 24, -- how many the bot answers in one run
	leads = { 0.05, 0.1, 0.15, 0.2 }, -- how long before the blade arrives the bot presses
	attackHitTime = 0.3, -- attack 1 of the player's combo
}
