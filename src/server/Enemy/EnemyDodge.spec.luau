--!strict
local EnemyDodge = require("./EnemyDodge")
local EnemyState = require("./EnemyState")

local RULES = {
	chance = 0.2,
	range = 16,
	halfAngle = 90,
	reaction = 0.1,
	duration = 0.5,
	protect = 0.3,
	cooldown = 5,
	distance = 9,
	backChance = 0.3,
	startSpeed = 1.5,
}

local SETTINGS = {
	maxHealth = 100,
	leashDistance = 60,
	respawnDelay = 10,
	sight = { range = 35, halfAngle = 60, closeRange = 10 },
	swing = {
		startDistance = 6,
		holdMax = 0,
		pause = { min = 1, max = 1 },
		lockTime = 0.2,
		lungeTime = 0.3,
		strikeTime = 0.1,
		stopDistance = 4,
		followUp = { link = 0.05, windUp = 0.3, holdMax = 0, lunge = 5 },
	},
	combos = { { 1 } },
	attacks = {
		{
			windUp = 0.6,
			recovery = 0.5,
			hit = { range = 7, halfAngle = 50, maxHeight = 4 },
			lunge = 8,
			flinchable = true,
		},
	},
	flinch = { duration = 0.3, immunity = 2 },
	dodge = RULES,
}

local function yes(): number
	return 0
end

local function chasing(): EnemyState.State
	local state = table.clone(EnemyState.new(SETTINGS :: any))
	state.mode, state.target = "chase", 1
	return table.freeze(state)
end

-- The player swings from 5 studs ahead; the enemy faces -Z
local function threaten(state: EnemyState.State, now: number): EnemyState.State
	return EnemyState.threatened(state, 1, 0, -5, 0, -1, now, SETTINGS :: any, yes)
end

local function hit(state: EnemyState.State, now: number): EnemyState.State
	return (EnemyState.struck(state, 20, true, now, SETTINGS :: any, 0))
end

local function rolls(state: EnemyState.State, now: number): boolean
	return EnemyDodge.isBusy(assert(state.dodge, "no dodge"), now, RULES)
end

return {
	["dodges only when the chance says so, and not again during the cooldown"] = function()
		local state = EnemyDodge.new()
		local function no(): number
			return 0.2
		end
		assert(EnemyDodge.react(state, 10, RULES, no) == state, "rolled")
		local rolling = EnemyDodge.react(state, 10, RULES, yes)
		assert(EnemyDodge.isBusy(rolling, 10, RULES))
		assert(EnemyDodge.react(rolling, 12, RULES, yes) == rolling, "during the cooldown")
		assert(EnemyDodge.react(rolling, 15.2, RULES, yes) ~= rolling, "not ready again")
	end,
	["protects only briefly, from the start of the roll"] = function()
		local state = EnemyDodge.react(EnemyDodge.new(), 10, RULES, yes)
		assert(not EnemyDodge.protects(state, 10.05, RULES), "before it begins")
		assert(EnemyDodge.protects(state, 10.2, RULES))
		assert(not EnemyDodge.protects(state, 10.45, RULES), "the end of the roll")
		assert(EnemyDodge.isRolling(state, 10.45, RULES))
	end,
	["goes to a side or back, never toward the attacker"] = function()
		for _, back in { true, false } do
			local ways = EnemyDodge.ways({ readyAt = 0, side = 1, back = back }, 0, -4)
			assert(#ways == 3, "ways")
			for _, way in ways do
				assert(way.z >= -1e-9, "toward the attacker at -Z")
			end
			assert((ways[1].z > 0.9) == back, "back first only when meant")
		end
	end,
	["covers the whole distance"] = function()
		local state = EnemyDodge.react(EnemyDodge.new(), 10, RULES, yes)
		assert(EnemyDodge.share(state, 10, RULES) == 0, "moved early")
		assert(math.abs(EnemyDodge.share(state, 11, RULES) - 1) < 1e-9, "fell short")
		local half = EnemyDodge.share(state, 10.35, RULES)
		assert(half > 0.5 and half < 1, "fast at first")
	end,
	["a blow early in its roll does nothing, a later one lands"] = function()
		local state = threaten(chasing(), 10)
		assert(rolls(state, 10))
		assert(hit(state, 10.25) == state, "hit during the protection")
		assert(hit(state, 10.45).health == 80, "no damage")
	end,
	["a blow before the roll begins lands and stops it"] = function()
		local state = hit(threaten(chasing(), 10), 10.05)
		assert(state.health == 80 and not rolls(state, 10.06), "still rolling")
	end,
	["no dodge while it swings, reels or in the player's turn"] = function()
		for _, mode in { "swing", "flinch", "return" } do
			local state = table.clone(chasing())
			state.mode = mode :: any
			local after = threaten(table.freeze(state), 10)
			assert(not rolls(after, 10), mode)
		end
		local resting = table.clone(chasing())
		resting.guardFrom = 11
		assert(not rolls(threaten(table.freeze(resting), 10), 10), "the player's turn")
	end,
	["a parry of its blow ends the roll and keeps the cooldown"] = function()
		local state = EnemyState.parried(threaten(chasing(), 10), 10.2, 1)
		assert(not rolls(state, 10.25), "still rolling")
		assert(assert(state.dodge, "no dodge").readyAt > 15, "cooldown lost")
	end,
}
