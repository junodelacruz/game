--!strict
local Detection = require("./Detection")
local EnemyConfig = require("../../shared/Config/Enemy")
local EnemyState = require("./EnemyState")

local RULES: Detection.Rules = {
	instant = false,
	suspiciousAt = 0.25,
	investigateAt = 0.6,
	nearRate = 2,
	farRate = 1,
	edgeShare = 0.5,
	closeRate = 0.5,
	drainRate = 0.5,
	loseTime = 2,
	hearing = {
		runSpeed = 8,
		runRadius = 18,
		runRate = 0.5,
		fightRadius = 40,
		fightLevel = 0.7,
		cap = 0.8,
		sampleTime = 0.2,
		noiseTime = 0.25,
	},
	investigate = { lookTime = 3, timeout = 12 },
	search = { lookTime = 5, timeout = 15 },
	arrivalRadius = 4,
	lookTurnRate = 100,
}
local SIGHT = { range = 40, halfAngle = 60, closeRange = 10 }
local SETTINGS: EnemyState.Settings = {
	maxHealth = 100,
	leashDistance = 60,
	respawnDelay = 10,
	sight = SIGHT,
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
}
local HOME = { arrivalRadius = 2, returnTimeout = 15 }

type Player = { id: number, dx: number, dy: number, dz: number, running: boolean?, fighting: boolean? }
type Options = { hidden: boolean?, homeDistance: number?, z: number?, deltaTime: number? }

-- A player this far ahead of the enemy, which faces -Z; a negative distance is behind it
local function ahead(distance: number): Player
	return { id = 1, dx = 0, dy = 0, dz = -distance }
end

local function look(now: number, players: { Player }, options: Options?): EnemyState.View
	local set: Options = options or {}
	return {
		random = function()
			return 0
		end,
		now = now,
		x = 0,
		y = 0,
		z = set.z or 0,
		deltaTime = set.deltaTime or 0.1,
		homeDistance = set.homeDistance or 0,
		facingX = 0,
		facingZ = -1,
		players = players,
		hasLineOfSight = function()
			return not set.hidden
		end,
	}
end

local function update(state: EnemyState.State, now: number, players: { Player }, options: Options?): EnemyState.State
	return (EnemyState.update(state, look(now, players, options), SETTINGS, HOME, RULES))
end

local function expectMode(state: EnemyState.State, mode: string)
	assert(state.mode == mode, `expected {mode}, got {state.mode}`)
end

local function idle(): EnemyState.State
	return EnemyState.new(SETTINGS)
end

local function alerted(): EnemyState.State
	return update(idle(), 0, { ahead(20) }, { deltaTime = 1 })
end

local function rate(dx: number, dz: number): number
	return Detection.sightRate(dx, 0, dz, 0, -1, SIGHT, RULES)
end

return {
	["sight: faster near and straight ahead, slow behind, nothing out of reach"] = function()
		assert(rate(0, -10) > rate(0, -30), "distance")
		assert(rate(0, -20) > rate(15, -13), "angle")
		assert(rate(0, 8) == RULES.closeRate, "close behind")
		assert(rate(0, 12) == 0, "behind")
		assert(rate(0, -41) == 0, "too far")
	end,
	["sight: a wall stops it"] = function()
		local sensed = Detection.sense({ ahead(10) }, 0, -1, SIGHT, RULES, function()
			return false
		end)
		assert(sensed.seen == nil and sensed.rate == 0, "seen through a wall")
	end,
	["step: fills while seen, drains otherwise, and stays between 0 and 1"] = function()
		local seeing = { seen = ahead(10), rate = 1 }
		assert(Detection.step(0.2, seeing, 0.5, RULES, 0) == 0.7, "fill")
		assert(Detection.step(0.9, seeing, 1, RULES, 0) == 1, "over")
		assert(Detection.step(0.7, { rate = 0 }, 1, RULES, 0) < 0.21, "drain")
		assert(Detection.step(0.1, { rate = 0 }, 1, RULES, 0) == 0, "under")
		assert(Detection.step(0.7, { rate = 0 }, 1, RULES, 0.25) == 0.25, "floor")
	end,
	["step: running and fighting are heard through walls, but never find anybody"] = function()
		local running = ahead(15)
		running.running = true
		local state = idle()
		for index = 1, 40 do
			state = update(state, index * 0.1, { running }, { hidden = true })
		end
		expectMode(state, "investigate")
		assert(state.meter == RULES.hearing.cap and state.target == nil, "expected the cap and no target")

		local swinging = ahead(35)
		swinging.fighting = true
		expectMode(update(idle(), 0, { swinging }, { hidden = true }), "investigate")

		local far = ahead(19)
		far.running = true
		local same = idle()
		assert(update(same, 0, { far }, { hidden = true }) == same, "too far to hear")
	end,
	["isRunning: by the speed over the time between two samples"] = function()
		assert(Detection.isRunning(4, 0, 0.2, RULES), "20 studs a second")
		assert(not Detection.isRunning(1, 0, 0.2, RULES), "5 studs a second")
		assert(not Detection.isRunning(4, 0, 0, RULES), "no time")
	end,
	["unaware to alerted: suspicious, then investigating, then alerted"] = function()
		local state = idle()
		local modes: { string } = {}
		for index = 1, 10 do
			state = update(state, index * 0.1, { ahead(20) })
			if modes[#modes] ~= state.mode then
				table.insert(modes, state.mode)
			end
		end
		local seen = table.concat(modes, " ")
		-- The last update starts chasing
		assert(seen == "idle suspicious investigate chase", seen)
		assert(state.target == 1 and state.meter == 1, "expected a target")
	end,
	["idle: nothing there changes nothing"] = function()
		local state = idle()
		assert(update(state, 0, {}) == state, "expected the same table")
		assert(update(state, 0, { ahead(-20) }) == state, "behind it")
	end,
	["suspicious: a glimpse drains away again"] = function()
		local state = update(idle(), 0, { ahead(20) }, { deltaTime = 0.3 })
		expectMode(state, "suspicious")
		assert(EnemyState.action(state, look(0, {}), SETTINGS) == "watch", "expected it to look")
		state = update(state, 1, {}, { deltaTime = 2 })
		expectMode(state, "idle")
		assert(state.meter == 0, "expected an empty meter")
	end,
	["investigate: goes to where it saw, looks around, then walks home watching out"] = function()
		local state = update(idle(), 0, { ahead(30) }, { deltaTime = 0.6 })
		expectMode(state, "investigate")
		assert((state.lastSeen :: any).z == -30, "wrong place")
		assert(EnemyState.action(state, look(0, {}), SETTINGS) == "goSee", "expected to go")
		state = update(state, 1, {})
		state = update(state, 3, {}, { z = -28, homeDistance = 28 })
		assert(EnemyState.action(state, look(3, {}), SETTINGS) == "look", "expected to look around")
		expectMode(update(state, 5.9, {}, { z = -28, homeDistance = 28 }), "investigate")
		state = update(state, 6, {}, { z = -28, homeDistance = 28 })
		expectMode(state, "return")
		assert(state.wary and state.meter == nil, "expected it to watch out")
		-- It can still notice and be hurt on the way
		assert(EnemyState.damage(state, 10, 7, SETTINGS).health == 90, "expected damage")
		expectMode(update(state, 7, { ahead(20) }, { homeDistance = 20, deltaTime = 1 }), "chase")
	end,
	["investigate: gives up on a place it cannot get to"] = function()
		local state = update(idle(), 0, { ahead(30) }, { deltaTime = 0.6 })
		expectMode(update(state, 11.9, {}), "investigate")
		expectMode(update(state, 12, {}), "return")
	end,
	["alerted: keeps the target out of sight, then searches where it last saw them"] = function()
		local state = alerted()
		expectMode(state, "chase")
		state = update(state, 1, { ahead(50) }, { deltaTime = 1 })
		expectMode(state, "chase")
		assert((state.lastSeen :: any).z == -20, "it must not know where they went")
		state = update(state, 2, { ahead(50) }, { deltaTime = 1 })
		expectMode(state, "search")
		assert(state.target == 1 and state.meter == RULES.investigateAt, "still hunting them")
		assert(EnemyState.action(state, look(2, {}), SETTINGS) == "goSee", "expected to go")
		expectMode(update(state, 3, { ahead(20) }, { deltaTime = 1 }), "chase")
		state = update(state, 17, {})
		expectMode(state, "return")
		assert(state.target == nil, "expected to let them go")
	end,
	["search: a target that dies or leaves is let go"] = function()
		local state = update(alerted(), 1, {}, { deltaTime = 1 })
		expectMode(state, "return")
		state = update(update(alerted(), 1, { ahead(50) }, { deltaTime = 2 }), 2, {})
		expectMode(state, "return")
		assert(state.target == nil, "expected no target")
	end,
	["alerted: hearing the target keeps it on them"] = function()
		local running = ahead(15)
		running.running = true
		local state = alerted()
		for index = 1, 50 do
			state = update(state, index, { running }, { hidden = true, deltaTime = 1 })
		end
		expectMode(state, "chase")
		assert((state.lastSeen :: any).z == -15, "expected it to follow the sound")
	end,
	["alerted: still swings, and gives up past the leash"] = function()
		local state = update(alerted(), 1, { ahead(5) })
		expectMode(state, "swing")
		expectMode(update(alerted(), 1, { ahead(20) }, { homeDistance = 61 }), "return")
	end,
	["alert: a hit tells it where the attacker is"] = function()
		local at = { x = 0, y = 0, z = 8 }
		local hurt = EnemyState.damage(idle(), 10, 1, SETTINGS)
		local state = EnemyState.alert(hurt, 1, at, RULES)
		expectMode(state, "flinch")
		assert(state.target == 1 and state.meter == 1 and state.lastSeen == at, "expected to know")
		expectMode(update(state, 2, { ahead(-8) }, { hidden = true }), "chase")
		expectMode(EnemyState.alert(idle(), 1, at, RULES), "chase")
		local defeated = EnemyState.defeat(idle(), 1)
		assert(EnemyState.alert(defeated, 1, at, RULES) == defeated, "defeated")
	end,
	["instant: the switch notices at once, as before"] = function()
		local rules = table.clone(RULES)
		rules.instant = true
		local state = EnemyState.update(idle(), look(0, { ahead(35) }), SETTINGS, HOME, rules)
		expectMode(state, "chase")
		assert(state.meter == nil, "expected no meter")
		local same = idle()
		assert(EnemyState.alert(same, 1, { x = 0, y = 0, z = 0 }, rules) == same, "no alert")
	end,
	["awareness: what players are told"] = function()
		assert(Detection.awareness("idle", false) == "unaware", "idle")
		assert(Detection.awareness("investigate", false) == "investigating", "investigate")
		assert(Detection.awareness("search", true) == "searching", "search")
		assert(Detection.awareness("swing", true) == "alerted", "swing")
		assert(Detection.awareness("flinch", false) == "unaware", "flinch")
		assert(Detection.awareness("return", false) == "unaware", "return")
	end,
	["config: the real values make sense"] = function()
		local rules = EnemyConfig.detection
		assert(rules.suspiciousAt < rules.investigateAt, "thresholds")
		assert(rules.investigateAt <= rules.hearing.cap and rules.hearing.cap < 1, "hearing alone must not find")
		assert(rules.hearing.fightLevel <= rules.hearing.cap, "a swing alone must not find")
		assert(rules.hearing.noiseTime >= EnemyConfig.updateInterval, "a swing could go unheard")
		assert(rules.arrivalRadius >= EnemyConfig.path.waypointRadius, "it could never arrive")
	end,
}
