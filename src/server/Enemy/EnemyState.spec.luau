--!strict
local EnemyDodge = require("./EnemyDodge")
local EnemyGuard = require("./EnemyGuard")
local EnemyState = require("./EnemyState")
local EnemySwing = require("./EnemySwing")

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
	combos = { { 1 }, { 2 } },
	attacks = {
		{
			windUp = 0.6,
			recovery = 0.5,
			hit = { range = 7, halfAngle = 50, maxHeight = 4 },
			lunge = 8,
			flinchable = true,
		},
		{
			windUp = 0.6,
			recovery = 0.5,
			hit = { range = 7, halfAngle = 30, maxHeight = 4 },
			lunge = 10,
			flinchable = false,
		},
	},
	flinch = { duration = 0.3, immunity = 2 },
}
local HOME = { arrivalRadius = 2, returnTimeout = 15 }

type Player = { id: number, dx: number, dy: number, dz: number, rolledAgo: number? }

-- A player this far ahead of the enemy, which faces -Z
local function ahead(id: number, distance: number): Player
	return { id = id, dx = 0, dy = 0, dz = -distance }
end

local function look(now: number, players: { Player }, homeDistance: number?, hidden: boolean?): EnemyState.View
	return {
		random = function()
			return 0
		end,
		now = now,
		x = 0,
		y = 0,
		z = 0,
		deltaTime = 0.1,
		homeDistance = homeDistance or 0,
		facingX = 0,
		facingZ = -1,
		players = players,
		hasLineOfSight = function()
			return not hidden
		end,
	}
end

-- hidden puts a wall between the enemy and every player
local function update(
	state: EnemyState.State,
	now: number,
	players: { Player },
	homeDistance: number?,
	hidden: boolean?
): (EnemyState.State, { number })
	return EnemyState.update(state, look(now, players, homeDistance, hidden), SETTINGS, HOME)
end

-- Chasing player 1 since time 0
local function chasing(): EnemyState.State
	return (update(EnemyState.new(SETTINGS), 0, { ahead(1, 20) }))
end

-- Swinging at player 1 since time 10, so it lands at 10.6 and is over at 11.1
local function swinging(): EnemyState.State
	return (update(chasing(), 10, { ahead(1, 5) }))
end

-- One update with player 1 five studs ahead
local function near5(state: EnemyState.State, now: number, settings: any): (EnemyState.State, { number })
	return EnemyState.update(state, look(now, { ahead(1, 5) }), settings, HOME)
end

-- Its first swing, begun at 10, just after it landed
local function landedSwing(settings: any): EnemyState.State
	local state = near5(near5(EnemyState.new(settings), 0, settings), 10, settings)
	return (near5(state, 10.6, settings))
end

local function countering(): any
	local settings = table.clone(SETTINGS) :: any
	settings.combos = { { 1 } }
	settings.swing = table.clone(SETTINGS.swing)
	settings.swing.counter = { attack = 1, windUp = 0.4, window = 1.5 }
	return settings
end

local function returning(): EnemyState.State
	return (update(chasing(), 1, {}, 30))
end

local GUARD = {
	parryChance = 0.2,
	blockChance = 0.3,
	reaction = 0.1,
	holdTime = 0.9,
	cooldown = 1,
	parryWindow = 0.2,
	halfAngle = 70,
	range = 11,
	restAfterSwing = 0.4,
	breakCooldown = 5,
}
local STAGGER = {
	max = 100,
	hitCost = 1,
	blockCost = 1.5,
	parryRelief = 0,
	parriedFill = 45,
	chargedFill = 90,
	drain = 20,
	drainDelay = 2,
	stunTime = 1.5,
}
local FOOTWORK = {
	engageRange = 14,
	radius = 8,
	band = 2,
	retreatRadius = 11,
	retreatTime = 0.7,
	waitRadius = 12,
	speed = 0.5,
	acceleration = 5,
	switch = { min = 1, max = 2 },
	patience = { min = 1, max = 1 },
	whiff = { from = 0.3, to = 0.9 },
	afterRoll = { from = 0.3, to = 1 },
	heldGuard = 0.6,
	stareChance = 0,
	stareAfter = { min = 0.5, max = 0.5 },
	stareTime = { min = 2, max = 2 },
	stareBreakRange = 5.5,
	stareAnswer = 0.6,
	stareParryChance = 0.3,
}

local function fighter(): any
	local settings = countering()
	settings.guard, settings.footwork, settings.stagger = GUARD, FOOTWORK, STAGGER
	return settings
end

-- Chasing player 1, with its guard rising against their swing at time 5: up from 5.1 to 6. roll 0 parries.
local function guarding(settings: any, roll: number): EnemyState.State
	local state = near5(EnemyState.new(settings), 0, settings)
	return EnemyState.threatened(state, 1, 0, -5, 0, -1, 5, settings, function()
		return roll
	end)
end

-- The Swordsman's own defence, chasing player 1, who swings from 5 studs ahead
local SWORDSMAN = require("../../shared/Config/Enemies/Swordsman")

local function defender(): (any, EnemyState.State)
	local settings = fighter()
	settings.guard, settings.dodge = SWORDSMAN.guard, SWORDSMAN.dodge
	return settings, near5(EnemyState.new(settings), 0, settings)
end

local function swungAt(state: EnemyState.State, now: number, settings: any, roll: number): EnemyState.State
	return EnemyState.threatened(state, 1, 0, -5, 0, -1, now, settings, function()
		return roll
	end)
end

local function defence(state: EnemyState.State, now: number, settings: any): string
	if state.dodge and EnemyDodge.isBusy(state.dodge, now, settings.dodge) then
		return "dodge"
	end
	return if state.guard and EnemyGuard.isBusy(state.guard, now) then "guard" else "none"
end

local function expectMode(state: EnemyState.State, mode: string)
	assert(state.mode == mode, `expected {mode}, got {state.mode}`)
end

return {
	["idle: stays until it notices somebody"] = function()
		local idle = EnemyState.new(SETTINGS)
		assert(update(idle, 0, {}) == idle, "nobody there")
		assert(update(idle, 0, { ahead(1, 36) }) == idle, "too far")
		assert(update(idle, 0, { ahead(1, 5) }, 0, true) == idle, "behind a wall")
		local state = update(idle, 0, { ahead(1, 35) })
		expectMode(state, "chase")
		assert(state.target == 1, "wrong target")
	end,
	["chase: goes on out of sight, and no change returns the same state"] = function()
		local state = chasing()
		assert(update(state, 1, { ahead(1, 50) }, 0, true) == state, "expected the same table")
		assert(update(state, 1, { ahead(1, 20), ahead(2, 10) }) == state, "a nearer player must not take over")
	end,
	["chase: gives up past the leash, not at it"] = function()
		local state = chasing()
		assert(update(state, 1, { ahead(1, 20) }, 60) == state, "at the leash")
		local after = update(state, 1, { ahead(1, 20) }, 60.01)
		expectMode(after, "return")
		assert(after.target == nil, "expected no target")
	end,
	["chase: a target that dies or leaves makes way for another, or for going home"] = function()
		local other = update(chasing(), 1, { ahead(2, 20) })
		expectMode(other, "chase")
		assert(other.target == 2, "expected the other player")
		expectMode(update(chasing(), 1, { ahead(2, 20) }, 0, true), "return")
	end,
	["swing: starts within the attack distance and aims at the target"] = function()
		local state = chasing()
		assert(update(state, 10, { ahead(1, 6.01) }) == state, "too far")
		assert(update(state, 10, { { id = 1, dx = 0, dy = 5, dz = -3 } }) == state, "too high")
		local after = update(state, 10, { { id = 1, dx = 6, dy = 0, dz = 0 } })
		expectMode(after, "swing")
		local swing = assert(after.swing, "expected a swing")
		assert(swing.aimX == 1 and swing.aimZ == 0, "wrong aim")
		assert(after.target == 1, "expected to keep the target")
	end,
	["swing: lands once, at the end of the wind-up"] = function()
		local state = swinging()
		local early, earlyHits = update(state, 10.59, { ahead(1, 5) })
		assert(not (early.swing :: any).landed and #earlyHits == 0, "too early")
		local landed, hits = update(state, 10.6, { ahead(1, 5) })
		assert(#hits == 1 and hits[1] == 1, "expected a hit")
		local after, again = update(landed, 10.7, { ahead(1, 5) })
		assert(after == landed and #again == 0, "must not land twice")
	end,
	["swing: misses a target that got out after the aim locked"] = function()
		local locked = update(swinging(), 10.4, { ahead(1, 5) })
		for _, player in { ahead(1, 7.01), { id = 1, dx = 5, dy = 0, dz = 0 } } do
			local state, hits = update(locked, 10.6, { player })
			assert(#hits == 0, "expected a miss")
			local swing = assert(state.swing, "expected a swing")
			assert(swing.aimX == 0 and swing.aimZ == -1, "the aim moved")
		end
	end,
	["swing: turns after its target before the aim locks"] = function()
		local turned = update(swinging(), 10.3, { { id = 1, dx = 5, dy = 0, dz = 0 } })
		local swing = assert(turned.swing, "expected a swing")
		assert(swing.aimX == 1 and swing.aimZ == 0, "expected it to turn")
		local _, hits = update(turned, 10.6, { { id = 1, dx = 5, dy = 0, dz = 0 } })
		assert(#hits == 1, "expected a hit")
	end,
	["swing: hits everybody in reach"] = function()
		local _, hits = update(swinging(), 10.6, { ahead(1, 5), ahead(2, 7), ahead(3, 8) })
		assert(table.concat(hits, " ") == "1 2", `hit {table.concat(hits, " ")}`)
	end,
	["swing: a wall stops it from starting, and from hitting"] = function()
		local state = chasing()
		assert(update(state, 10, { ahead(1, 5) }, 0, true) == state, "expected no swing at a wall")
		local landed, hits = update(swinging(), 10.6, { ahead(1, 5) }, 0, true)
		assert(#hits == 0, "expected the wall to stop the hit")
		assert((landed.swing :: any).landed, "expected the swing to be spent")
	end,
	["swing: the next one waits for the end and the pause"] = function()
		local near = { ahead(1, 5) }
		local state = update(swinging(), 10.6, near)
		expectMode(update(state, 11.09, near), "swing")
		state = update(state, 11.1, near)
		expectMode(state, "chase")
		assert(state.swing == nil, "expected no swing")
		assert(update(state, 12.09, near) == state, "still in the pause")
		expectMode(update(state, 12.11, near), "swing")
	end,
	["footwork: it circles and waits, then attacks"] = function()
		local settings = fighter()
		local state = near5(EnemyState.new(settings), 0, settings)
		state = near5(state, 1, settings)
		expectMode(state, "chase")
		assert(EnemyState.action(state, look(1, { ahead(1, 5) }), settings) == "circle", "unexpected")
		assert(EnemyState.action(state, look(1, { ahead(1, 20) }), settings) == "chase", "too far to circle")
		expectMode(near5(state, 1.9, settings), "chase")
		expectMode(near5(state, 2, settings), "swing")
	end,
	["turns: out of turn it does not attack, however long it waits, and circles"] = function()
		local settings = fighter()
		local state = near5(EnemyState.new(settings), 0, settings)
		for now = 1, 20 do
			local view = look(now, { ahead(1, 5) })
			view.waiting = true
			state = EnemyState.update(state, view, settings, HOME)
			assert(state.mode == "chase", "it must not attack")
			assert(EnemyState.action(state, view, settings) == "circle", "expected to circle")
		end
	end,
	["turns: out of turn it drops the answer it owes, so that it can still defend itself"] = function()
		local settings = fighter()
		local state = table.clone(near5(EnemyState.new(settings), 0, settings))
		state.punished = true
		local view = look(1, { ahead(1, 5) })
		view.waiting = true
		local after = EnemyState.update(table.freeze(state), view, settings, HOME)
		assert(after.mode == "chase" and not after.punished, "unexpected")
	end,
	["footwork: it punishes a whiffed swing without waiting"] = function()
		local settings = fighter()
		local state = near5(EnemyState.new(settings), 0, settings)
		local whiffed = { id = 1, dx = 0, dy = 0, dz = -5, attackedAgo = 0.5 }
		expectMode(EnemyState.update(state, look(1, { whiffed :: any }), settings, HOME), "swing")
	end,
	["footwork: a guard held too long is answered with the punishing attack"] = function()
		local settings = fighter()
		settings.guardPunish = { { 2 } }
		local state = near5(EnemyState.new(settings), 0, settings)
		local turtle = { id = 1, dx = 0, dy = 0, dz = -5, guardedFor = 1 }
		local after = EnemyState.update(state, look(1, { turtle :: any }), settings, HOME)
		assert((after.swing :: any).attack == 2, "expected the guard breaker")
	end,
	["stare: it waits behind its guard, blocks a swing and then answers"] = function()
		local settings = fighter()
		settings.footwork = table.clone(FOOTWORK)
		settings.footwork.stareChance = 1
		local state = near5(near5(EnemyState.new(settings), 0, settings), 1, settings)
		-- At 5 studs it would be close enough to end it
		local far = { ahead(1, 8) }
		local function at(current: EnemyState.State, now: number, players: any): EnemyState.State
			return (EnemyState.update(current, look(now, players), settings, HOME))
		end
		state = at(state, 1.5, far)
		assert(EnemyState.action(state, look(1.5, far), settings) == "face", "it should stand")
		assert(EnemyState.action(state, look(1.7, far), settings) == "guard", "behind its guard")
		local blocked, outcome = EnemyState.struck(state, 20, true, 2, settings, 2)
		assert(outcome == "block" and blocked.health == 100, "expected a block")
		assert((blocked.guard :: any).to == 2.6, "the stance should come down soon")
		local swung = at(at(blocked, 2.1, { ahead(1, 5) }), 2.7, { ahead(1, 5) })
		expectMode(swung, "swing")
		local parrying = EnemyState.threatened(state, 1, 0, -8, 0, -1, 2, settings, function()
			return 0
		end)
		local _, parried = EnemyState.struck(parrying, 20, true, 2.2, settings, 2)
		assert(parried == "parry", "expected a parry")
	end,
	["stare: it does not last"] = function()
		local settings = fighter()
		settings.footwork = table.clone(FOOTWORK)
		settings.footwork.stareChance = 1
		local far = { ahead(1, 6) }
		local state = near5(EnemyState.new(settings), 0, settings)
		for _, now in { 1, 1.5, 2, 3, 3.5 } do
			state = EnemyState.update(state, look(now, far), settings, HOME)
		end
		expectMode(state, "swing")
	end,
	["guard: a block stops the damage, and it answers once the guard is down"] = function()
		local settings = fighter()
		local state = guarding(settings, 0.3)
		assert(EnemyState.action(state, look(5.2, { ahead(1, 5) }), settings) == "guard", "unexpected")
		expectMode(near5(state, 5.2, settings), "chase")
		local after, outcome = EnemyState.struck(state, 20, true, 5.2, settings, 2)
		assert(outcome == "block" and after.health == 100, "unexpected")
		expectMode(near5(after, 5.5, settings), "chase")
		expectMode(near5(after, 6, settings), "swing")
	end,
	["guard: a parry stops the damage and brings the counter"] = function()
		local settings = fighter()
		local after, outcome = EnemyState.struck(guarding(settings, 0), 20, true, 5.2, settings, 2)
		assert(outcome == "parry" and after.health == 100 and after.punished, "unexpected")
		local swinging_ = near5(after, 6, settings)
		assert((swinging_.swing :: any).counter, "unexpected")
	end,
	["guard: enough pressure breaks it and leaves it open"] = function()
		local settings = fighter()
		local state = guarding(settings, 0.3)
		local outcome: string? = nil
		for index = 1, 3 do
			state, outcome = EnemyState.struck(state, 25, true, 5.1 + index * 0.1, settings, 2)
		end
		assert(outcome == "break", "unexpected")
		expectMode(state, "flinch")
		assert(math.abs((state.flinchUntil :: number) - (5.4 + STAGGER.stunTime)) < 1e-9, "wrong stagger")
		local hurt = EnemyState.struck(state, 20, true, 6, settings, 2)
		assert(hurt.health == 80, "open while broken")
	end,
	["guard: a blow from behind goes through and takes the guard down"] = function()
		local settings = fighter()
		local after, outcome = EnemyState.struck(guarding(settings, 0.3), 20, false, 5.2, settings, 2)
		assert(outcome == nil and after.health == 80, "unexpected")
		expectMode(after, "flinch")
		assert(EnemyState.action(after, look(5.2, { ahead(1, 5) }), settings) ~= "guard", "unexpected")
	end,
	["guard: home again after giving up, it guards and circles as new"] = function()
		local settings = fighter()
		-- A block has filled the meter before it gives up and walks home
		local drained = EnemyState.struck(guarding(settings, 0.3), 20, true, 5.2, settings, 2)
		local returning_ = EnemyState.update(drained, look(6.5, {}, 30), settings, HOME)
		expectMode(returning_, "return")
		local home = EnemyState.update(returning_, look(7, {}, 0), settings, HOME)
		expectMode(home, "idle")
		assert(home.footwork, "no footwork")
		assert((home.stagger :: any).value == 0 and (home.guard :: any).to == nil, "guard or meter not as new")
		local again = near5(near5(home, 20, settings), 21, settings)
		assert(EnemyState.action(again, look(21, { ahead(1, 5) }), settings) == "circle", "expected circling")
		local raised = EnemyState.threatened(again, 1, 0, -5, 0, -1, 21, settings, function()
			return 0
		end)
		assert(raised ~= again, "expected a guard")
	end,
	["guard: leaving the chase takes it down"] = function()
		local settings = fighter()
		local state = guarding(settings, 0.3)
		local gone = EnemyState.update(state, look(5.3, {}, 30), settings, HOME)
		expectMode(gone, "return")
		assert((gone.guard :: any).to == nil, "still up")
	end,
	["guard: not while it swings, nor in the player's turn after its swing"] = function()
		local settings = fighter()
		local function threaten(state: EnemyState.State, now: number): EnemyState.State
			return EnemyState.threatened(state, 1, 0, -5, 0, -1, now, settings, function()
				return 0
			end)
		end
		local state = near5(EnemyState.new(settings), 0, settings)
		local swing = near5(near5(state, 1, settings), 2, settings)
		expectMode(swing, "swing")
		assert(threaten(swing, 2.1) == swing, "unexpected")
		local over = near5(near5(swing, 2.6, settings), 3.1, settings)
		expectMode(over, "chase")
		assert(threaten(over, 3.2) == over, "the player's turn")
		assert(threaten(over, 3.6) ~= over, "unexpected")
		assert(threaten(state, 5) ~= state, "unexpected")
		local other = EnemyState.threatened(state, 2, 0, -5, 0, -1, 5, settings, function()
			return 0
		end)
		assert(other == state, "only against its target")
	end,
	["swing: a late update still lands it before it ends"] = function()
		local state, hits = update(swinging(), 15, { ahead(1, 5) })
		expectMode(state, "chase")
		assert(#hits == 1, "expected a hit")
	end,
	["swing: a target dying in the wind-up is let go at once, but the swing goes on"] = function()
		local state = update(swinging(), 10.3, {})
		expectMode(state, "swing")
		assert(state.target == nil, "expected no target")
		local landed, hits = update(state, 10.6, { ahead(2, 7) })
		assert(#hits == 1 and hits[1] == 2, "expected to hit who is there now")
		landed = update(landed, 10.7, {})
		expectMode(update(landed, 11.1, {}), "return")
	end,
	["swing: a target dying in the wind-up makes way for another noticed player"] = function()
		local state = update(swinging(), 10.3, { ahead(2, 20) })
		expectMode(state, "swing")
		assert(state.target == 2, "expected the other player")
		assert((state.swing :: any).startedAt == 10, "expected the same swing")
	end,
	["return: ignores players until it is home, then is idle at full health"] = function()
		local state = update(EnemyState.damage(chasing(), 40, 0.5, SETTINGS), 1, {}, 30)
		assert(state.health == 60, "expected to still be hurt")
		assert(update(state, 3, { ahead(1, 3) }, 2.01) == state, "expected to walk on")
		local home = update(state, 4, { ahead(1, 3) }, 2)
		expectMode(home, "idle")
		assert(home.health == 100, "expected full health")
		expectMode(update(home, 4.1, { ahead(1, 3) }), "chase")
	end,
	["return: a short way home does not skip the pause between swings"] = function()
		local state = update(swinging(), 11.1, {})
		state = update(state, 11.2, {})
		expectMode(state, "idle")
		state = update(state, 11.3, { ahead(1, 5) })
		assert(update(state, 12, { ahead(1, 5) }) == state, "too soon")
		expectMode(update(state, 12.2, { ahead(1, 5) }), "swing")
	end,
	["damage: lowers health and changes nothing else in a locked swing"] = function()
		local before = swinging()
		local state = EnemyState.damage(before, 30, 10.4, SETTINGS)
		assert(state.health == 70 and before.health == 100, "wrong health")
		assert(state.mode == "swing" and state.swing == before.swing and state.target == 1, "expected the same swing")
	end,
	["damage: nothing, less than nothing and NaN do nothing"] = function()
		local state = chasing()
		for _, amount in { 0, -5, 0 / 0 } do
			assert(EnemyState.damage(state, amount, 1, SETTINGS) == state, `damaged by {amount}`)
		end
	end,
	["return: after the time limit it is put at home"] = function()
		local state = returning() -- since 1
		local waiting = update(state, 15.99, {}, 30)
		assert(waiting == state, "too soon")
		local home = update(state, 16, {}, 30)
		expectMode(home, "idle")
		assert(home.health == 100, "expected full health")
		assert(EnemyState.teleportsHome(state, home, 30, HOME), "expected a teleport")
	end,
	["teleportsHome: not when it walked there, nor for a respawn"] = function()
		local state = returning()
		assert(not EnemyState.teleportsHome(state, update(state, 5, {}, 2), 2, HOME), "it walked")
		local defeated = EnemyState.damage(chasing(), 100, 1, SETTINGS)
		local respawned = EnemyState.respawn(defeated, 11, SETTINGS)
		assert(not EnemyState.teleportsHome(defeated, respawned, 30, HOME), "it respawned")
	end,
	["damage: none on the way home"] = function()
		local state = returning()
		assert(EnemyState.damage(state, 1000, 2, SETTINGS) == state, "expected no damage")
		assert(EnemyState.damage(update(state, 3, {}, 0), 40, 4, SETTINGS).health == 60, "expected damage once home")
	end,
	["defeat: takes a lost body from any mode, once"] = function()
		for _, state in { EnemyState.new(SETTINGS), chasing(), swinging(), returning() } do
			local defeated = EnemyState.defeat(state, 20)
			expectMode(defeated, "defeated")
			assert(defeated.target == nil and defeated.swing == nil and defeated.health == 0, "expected nothing left")
			assert(EnemyState.defeat(defeated, 25) == defeated, "must not put off the respawn")
			expectMode(EnemyState.respawn(defeated, 30, SETTINGS), "idle")
		end
	end,
	["action: what the body does in each mode"] = function()
		local function expectAction(state: EnemyState.State, view: EnemyState.View, action: string)
			local actual = EnemyState.action(state, view, SETTINGS)
			assert(actual == action, `expected {action}, got {actual}`)
		end
		expectAction(EnemyState.new(SETTINGS), look(0, {}), "stand")
		expectAction(swinging(), look(10, { ahead(1, 20) }), "swing")
		expectAction(returning(), look(1, { ahead(1, 5) }), "home")
		expectAction(EnemyState.defeat(chasing(), 1), look(1, {}), "stand")
		expectAction(chasing(), look(1, { ahead(1, 6.01) }), "chase")
		expectAction(chasing(), look(1, { ahead(1, 6) }), "face")
		expectAction(chasing(), look(1, { ahead(1, 6) }, 0, true), "chase")
	end,
	["defeat: at 0 health, and only once"] = function()
		local state = EnemyState.damage(chasing(), 99, 5, SETTINGS)
		expectMode(state, "flinch")
		state = EnemyState.damage(state, 20, 5, SETTINGS)
		expectMode(state, "defeated")
		assert(state.health == 0 and state.target == nil, "expected no health and no target")
		assert(EnemyState.damage(state, 20, 6, SETTINGS) == state, "expected no more damage")
	end,
	["defeat: cancels a swing"] = function()
		local state = EnemyState.damage(swinging(), 100, 10.5, SETTINGS)
		assert(state.swing == nil, "expected no swing")
		local after, hits = update(state, 10.6, { ahead(1, 5) })
		assert(after == state and #hits == 0, "expected no hit")
	end,
	["respawn: after the delay, as new"] = function()
		local state = EnemyState.damage(swinging(), 100, 20, SETTINGS)
		assert(EnemyState.respawn(state, 29.99, SETTINGS) == state, "too soon")
		local fresh = EnemyState.respawn(state, 30, SETTINGS)
		expectMode(fresh, "idle")
		assert(fresh.health == 100 and fresh.nextSwingAt == nil and fresh.defeatedAt == nil, "expected a fresh state")
	end,
	["respawn: does nothing to a living enemy"] = function()
		local state = chasing()
		assert(EnemyState.respawn(state, 100, SETTINGS) == state, "expected the same table")
	end,
	["isVisible: a defeated enemy stays for a moment"] = function()
		local state = chasing()
		assert(EnemyState.isVisible(state, 100, 1), "alive")
		state = EnemyState.damage(state, 100, 20, SETTINGS)
		assert(EnemyState.isVisible(state, 20.99, 1), "just defeated")
		assert(not EnemyState.isVisible(state, 21, 1), "expected it to be gone")
	end,
	["targetChange: who leaves and who enters combat"] = function()
		local function expectChange(before: EnemyState.State, after: EnemyState.State, lost: number?, gained: number?)
			local actualLost, actualGained = EnemyState.targetChange(before, after)
			assert(actualLost == lost and actualGained == gained, `lost {actualLost}, gained {actualGained}`)
		end
		local idle, state = EnemyState.new(SETTINGS), chasing()
		expectChange(idle, state, nil, 1)
		expectChange(state, swinging(), nil, nil)
		expectChange(state, update(state, 1, { ahead(2, 20) }), 1, 2)
		expectChange(state, returning(), 1, nil)
		expectChange(state, EnemyState.damage(state, 100, 1, SETTINGS), 1, nil)
	end,
	["parry: it loses its swing, also a locked one, and cannot attack for the recovery"] = function()
		local players = { ahead(1, 4) }
		local state = EnemyState.update(EnemyState.new(SETTINGS), look(0, players), SETTINGS, HOME)
		state = EnemyState.update(state, look(0.1, players), SETTINGS, HOME)
		expectMode(state, "swing")
		state = EnemyState.update(state, look(0.75, players), SETTINGS, HOME)
		local parried = EnemyState.parried(state, 0.85, 1.2)
		expectMode(parried, "flinch")
		assert(parried.swing == nil, "still swinging")
		expectMode(EnemyState.update(parried, look(2, players), SETTINGS, HOME), "flinch")
		expectMode(EnemyState.update(parried, look(2.06, players), SETTINGS, HOME), "chase")
	end,
	["parry: a hit during the recovery hurts but does not cut it short"] = function()
		local players = { ahead(1, 4) }
		local state = EnemyState.update(EnemyState.new(SETTINGS), look(0, players), SETTINGS, HOME)
		local parried = EnemyState.parried(state, 1, 1.2)
		local damaged = EnemyState.damage(parried, 10, 1.5, SETTINGS)
		assert(damaged.health == 90 and damaged.flinchUntil == 2.2, "the recovery changed")
	end,
	["parry: a defeated enemy stays defeated"] = function()
		local state = EnemyState.defeat(EnemyState.new(SETTINGS), 1)
		assert(EnemyState.parried(state, 2, 1.2) == state, "it changed")
	end,
	["flinch: a hit stops a light swing before its aim locks, then it goes on"] = function()
		local state = EnemyState.damage(swinging(), 30, 10.39, SETTINGS)
		expectMode(state, "flinch")
		assert(state.swing == nil and state.target == 1 and state.health == 70, "wrong state")
		local same, hits = update(state, 10.6, { ahead(1, 5) })
		assert(same == state and #hits == 0, "expected to stand still")
		expectMode(update(state, 10.7, { ahead(1, 5) }), "chase")
	end,
	["flinch: not once the aim has locked, nor a heavy swing"] = function()
		local locked = EnemyState.damage(swinging(), 30, 10.41, SETTINGS)
		expectMode(locked, "swing")
		local view = look(10, { ahead(1, 5) })
		view.random = function()
			return 0.9
		end
		local heavy = EnemyState.update(chasing(), view, SETTINGS, HOME)
		assert((heavy.swing :: any).attack == 2, "expected the heavy attack")
		expectMode(EnemyState.damage(heavy, 30, 10.1, SETTINGS), "swing")
	end,
	["flinch: not again until it has been over for a while"] = function()
		local state = EnemyState.damage(chasing(), 10, 5, SETTINGS)
		state = update(state, 5.3, { ahead(1, 20) })
		expectMode(state, "chase")
		expectMode(EnemyState.damage(state, 10, 7.29, SETTINGS), "chase")
		expectMode(EnemyState.damage(state, 10, 7.31, SETTINGS), "flinch")
	end,
	["flinch: an unaware enemy at home goes back to standing, still hurt"] = function()
		local state = EnemyState.damage(EnemyState.new(SETTINGS), 10, 1, SETTINGS)
		state = update(state, 1.3, {})
		expectMode(state, "idle")
		assert(state.health == 90, "must not heal")
	end,
	["action: a flinching enemy faces its target"] = function()
		local state = EnemyState.damage(chasing(), 10, 5, SETTINGS)
		assert(EnemyState.action(state, look(5, { ahead(1, 20) }), SETTINGS) == "face", "expected to face")
	end,
	["combo: a second swing follows the first and hits, then the enemy recovers"] = function()
		local settings = table.clone(SETTINGS)
		settings.combos = { { 1, 1 } }
		local players = { ahead(1, 5) }
		local function step(state: EnemyState.State, now: number)
			return EnemyState.update(state, look(now, players), settings, HOME)
		end
		local state = step(step(EnemyState.new(settings), 0), 10)
		local first, hits = step(state, 10.6)
		assert(#hits == 1 and (first.swing :: any).step == 1, "expected the first hit")
		local second, none = step(first, 10.66)
		local swing = assert(second.swing, "expected the follow-up")
		assert(swing.step == 2 and swing.startedAt == 10.66 and #none == 0, "wrong follow-up")
		local landed, again = step(second, 10.97)
		assert(#again == 1, "expected the second hit")
		expectMode(step(landed, 11.4), "swing")
		expectMode(step(landed, 11.47), "chase")
	end,
	["combo: a late update lands the first hit before it follows"] = function()
		local settings = table.clone(SETTINGS)
		settings.combos = { { 1, 1 } }
		local players = { ahead(1, 5) }
		local state = EnemyState.update(EnemyState.new(settings), look(0, players), settings, HOME)
		state = EnemyState.update(state, look(10, players), settings, HOME)
		local landed, hits = EnemyState.update(state, look(15, players), settings, HOME)
		assert(#hits == 1 and (landed.swing :: any).step == 1, "expected only the first hit")
		local following = EnemyState.update(landed, look(15.01, players), settings, HOME)
		assert((following.swing :: any).step == 2, "expected the follow-up")
	end,
	["combo: a target that got away ends it with a full recovery"] = function()
		local settings = table.clone(SETTINGS)
		settings.combos = { { 1, 1 } }
		local function step(state: EnemyState.State, now: number, distance: number)
			return EnemyState.update(state, look(now, { ahead(1, distance) }), settings, HOME)
		end
		local state = step(step(EnemyState.new(settings), 0, 5), 10, 5)
		state = step(state, 10.6, 5)
		state = step(state, 10.66, 12)
		assert((state.swing :: any).step == 1, "expected no follow-up")
		expectMode(step(state, 11.09, 5), "swing")
		assert((step(state, 11.09, 5).swing :: any).step == 1, "the combo came back")
		expectMode(step(state, 11.1, 5), "chase")
	end,
	["combo: a parry cuts the rest of it"] = function()
		local settings = table.clone(SETTINGS)
		settings.combos = { { 1, 1 } }
		local players = { ahead(1, 5) }
		local state = EnemyState.update(EnemyState.new(settings), look(0, players), settings, HOME)
		state = EnemyState.update(state, look(10, players), settings, HOME)
		state = EnemyState.update(state, look(10.6, players), settings, HOME)
		state = EnemyState.update(state, look(10.66, players), settings, HOME)
		local parried = EnemyState.parried(state, 10.75, 1.2)
		assert(parried.swing == nil, "still swinging")
		local after, hits = EnemyState.update(parried, look(10.97, players), settings, HOME)
		assert(after == parried and #hits == 0, "expected no second hit")
	end,
	["counter: hit in its recovery, it answers as soon as the swing is over, unflinched"] = function()
		local settings = countering()
		local state = landedSwing(settings)
		state = EnemyState.damage(state, 10, 10.9, settings)
		assert(state.punished and state.mode == "swing", "expected it to remember")
		state = near5(state, 11.1, settings)
		assert(state.mode == "chase" and state.nextSwingAt == 11.1, "expected no pause")
		state = near5(state, 11.2, settings)
		local swing = assert(state.swing, "expected the counter")
		assert(swing.counter and swing.startedAt == 11.2 and not state.punished, "wrong swing")
		local hit = EnemyState.damage(state, 10, 11.25, settings)
		assert(hit.mode == "swing", "a counter cannot be flinched")
		local _, hits = near5(hit, 11.6, settings)
		assert(#hits == 1, "expected it to land")
	end,
	["counter: hit soon after its swing, it answers at once; later, it flinches"] = function()
		local settings = countering()
		local over = near5(landedSwing(settings), 11.1, settings)
		assert(over.nextSwingAt == 12.1 and not over.punished, "the usual pause")
		local soon = EnemyState.damage(over, 10, 11.5, settings)
		assert(soon.mode == "chase" and soon.punished and soon.nextSwingAt == 11.5, "expected a counter")
		local late = EnemyState.damage(over, 10, 12.7, settings)
		assert(late.mode == "flinch" and not late.punished, "the window is over")
	end,
	["counter: a parry earns its whole recovery"] = function()
		local settings = countering()
		local state = EnemyState.damage(landedSwing(settings), 10, 10.9, settings)
		state = EnemyState.parried(state, 10.95, 1.2)
		assert(not state.punished and not state.openUntil, "no counter after a parry")
	end,
	["combo: a follow-up cannot be flinched"] = function()
		local settings = table.clone(SETTINGS)
		settings.combos = { { 1, 1 } }
		local state = landedSwing(settings)
		state = near5(state, 10.66, settings)
		assert((state.swing :: any).step == 2, "expected the follow-up")
		assert(EnemyState.damage(state, 10, 10.7, settings).mode == "swing", "flinched out of its combo")
	end,
	["two enemies on one player do not affect each other"] = function()
		local players = { ahead(1, 5) }
		local first, second = swinging(), swinging()
		first = EnemyState.damage(first, 100, 10.5, SETTINGS)
		local after, hits = update(second, 10.6, players)
		assert(first.target == nil and after.target == 1, "expected only the second to keep its target")
		assert(#hits == 1 and after.health == 100, "expected the second to hit, unhurt")
	end,
	["swing: an attack with a catch reaches a player who rolled out of its arc"] = function()
		local settings = table.clone(SETTINGS) :: any
		local attack = table.clone(SETTINGS.attacks[1]) :: any
		attack.kind, attack.catchRange, attack.catchTime = "undodgeable", 18, 0.8
		settings.attacks = { attack }
		settings.combos = { { 1 } }
		local function hitsOn(player: Player, with: any): number
			local state = EnemyState.update(chasing(), look(10, { ahead(1, 5) }), with, HOME)
			local _, hits = EnemyState.update(state, look(10.6, { player }), with, HOME)
			return #hits
		end
		local rolled = ahead(1, 15)
		rolled.rolledAgo = 0.3
		assert(hitsOn(rolled, settings) == 1, "a roll got away")
		assert(hitsOn(ahead(1, 15), settings) == 0, "walking that far is not caught")
		assert(hitsOn(rolled, SETTINGS) == 0, "only an attack with a catch follows")
	end,
	["swing: it turns after a caught roll past its lock, and stops doing so later"] = function()
		local settings = table.clone(SETTINGS) :: any
		local attack = table.clone(SETTINGS.attacks[1]) :: any
		attack.kind, attack.catchRange, attack.catchTime, attack.catchFollow = "undodgeable", 18, 0.8, 0.25
		settings.attacks = { attack }
		settings.combos = { { 1 } }
		local state = EnemyState.update(chasing(), look(10, { ahead(1, 5) }), settings, HOME)
		local hitAt = EnemySwing.hitAt(state.swing :: any, attack)
		local function aside(rolledAgo: number): Player
			return { id = 1, dx = 14, dy = 0, dz = 0, rolledAgo = rolledAgo }
		end
		state = EnemyState.update(state, look(hitAt - 0.05, { aside(0.15) }), settings, HOME)
		local swing = state.swing :: any
		assert(swing.locked and swing.chasing and swing.aimX == 1, "did not go after the roll")
		state = EnemyState.update(state, look(hitAt + 0.3, { aside(0.5) }), settings, HOME)
		assert(state.swing and not state.swing.chasing, "still chasing")
	end,
	["stun: a stunned enemy stands without turning, and cannot swing until it ends"] = function()
		local settings = fighter()
		local state = EnemyState.damage(near5(EnemyState.new(settings), 0, settings), 35, 1, settings)
		state = EnemyState.stun(state, 1, 0.8, 2, settings)
		expectMode(state, "flinch")
		assert(EnemyState.action(state, look(1.5, { ahead(1, 5) }), settings) == "stunned", "it acts")
		local during = near5(state, 1.7, settings)
		assert(during.mode == "flinch" and during.swing == nil, "it swung while stunned")
		expectMode(near5(during, 1.81, settings), "chase")
	end,
	["defence: half of all swings are rolled from, the other half blocked or parried"] = function()
		local settings, state = defender()
		local count: { [string]: number } = {}
		for index = 0, 99 do
			local after = swungAt(state, 5, settings, (index + 0.5) / 100)
			local what = defence(after, 5, settings)
			if what == "guard" and (after.guard :: any).parry then
				what = "parry"
			end
			count[what] = (count[what] or 0) + 1
		end
		assert(count.dodge == 50 and count.guard == 38 and count.parry == 12, "wrong split")
	end,
	["defence: every swing of a fast combo meets a roll or a guard, whatever the one before did"] = function()
		for _, first in { 0.1, 0.9 } do
			for _, second in { 0.1, 0.9 } do
				local settings, state = defender()
				for index, roll in { first, second, first, second, second, first } do
					local now = 5 + (index - 1) * 16 / 30
					state = swungAt(state, now, settings, roll)
					assert(defence(state, now, settings) ~= "none", `swing {index} of {first}, {second}`)
				end
			end
		end
	end,
	["defence: it can roll out from behind its guard, and guard again soon after"] = function()
		local settings, state = defender()
		local guarded = swungAt(state, 5, settings, 0.9)
		local rolled = swungAt(guarded, 5.5, settings, 0.1)
		assert(defence(rolled, 5.65, settings) == "dodge", "no roll")
		assert(not EnemyGuard.isBusy(rolled.guard :: any, 5.65), "guard still up")
		assert(defence(swungAt(rolled, 6.2, settings, 0.9), 6.2, settings) == "guard", "no guard")
	end,
	["defence: a swing it cannot roll from is blocked"] = function()
		local settings, state = defender()
		local cooling = table.clone(state)
		cooling.dodge = table.freeze({ readyAt = 100, side = 1, back = false })
		local after = swungAt(table.freeze(cooling), 5, settings, 0.1)
		assert(defence(after, 5, settings) == "guard" and not (after.guard :: any).parry, "expected a block")
	end,
	["defence: none with its guard broken, also after the stun"] = function()
		local settings, state = defender()
		local broken = table.clone(state)
		broken.guard = EnemyGuard.broken(state.guard :: any, 5, settings.guard)
		local frozen = table.freeze(broken)
		for _, roll in { 0.1, 0.9 } do
			assert(swungAt(frozen, 8, settings, roll) == frozen, "defended with a broken guard")
			assert(defence(swungAt(frozen, 11, settings, roll), 11, settings) ~= "none", "never recovered")
		end
	end,
	["stun: its guard cannot go up or meet a blow"] = function()
		local settings = fighter()
		local state = EnemyState.stun(guarding(settings, 0.3), 5.2, 0.8, 2, settings)
		local threatened = EnemyState.threatened(state, 1, 0, -5, 0, -1, 5.4, settings, function()
			return 0
		end)
		assert(threatened == state, "raised while stunned")
		local hurt, outcome = EnemyState.struck(state, 20, true, 5.4, settings, 2)
		assert(outcome == nil and hurt.health == 80, "guarded while stunned")
		assert(hurt.flinchUntil == 6, "a hit changed the stun")
	end,
	["stun: immunity outlasts the stun, also through a swing"] = function()
		local state = near5(EnemyState.new(SETTINGS), 0, SETTINGS)
		state = EnemyState.stun(state, 1, 0.8, 2, SETTINGS)
		state = near5(state, 1.9, SETTINGS)
		assert(EnemyState.stun(state, 3.7, 0.8, 2, SETTINGS) == state, "chain-stunned")
		assert(EnemyState.stun(state, 3.8, 0.8, 2, SETTINGS) ~= state, "still immune")
		local swung = near5(state, 3, SETTINGS)
		expectMode(swung, "swing")
		assert(swung.stunUntil == 1.8, "the swing forgot the stun")
	end,
	["stun: not over a swing that the blow did not stop"] = function()
		local state = swinging()
		assert(EnemyState.stun(state, 10.5, 0.8, 2, SETTINGS) == state, "stunned out of its swing")
	end,
	["stagger: blows fill the meter, and full it stuns out of a swing that a heavy hit cannot stop"] = function()
		local settings = fighter()
		local state = swinging()
		local filling: any = table.clone(state)
		filling.stagger = { value = 90, at = 10, restAt = 12 }
		local after, outcome, staggered = EnemyState.struck(table.freeze(filling), 10, false, 10.5, settings, 2)
		assert(outcome == nil and staggered and after.swing == nil, "the swing carried on")
		assert(after.stunUntil == 10.5 + STAGGER.stunTime and (after.stagger :: any).value == 0, "no stun")
		assert(EnemyState.action(after, look(11, {}), settings) == "stunned", "not stunned")
	end,
	["stagger: within immunity of a stun it waits just short of full"] = function()
		local settings = fighter()
		local filling: any =
			table.clone(EnemyState.stun(near5(EnemyState.new(settings), 0, settings), 1, 1.2, 2, settings))
		filling.stagger = { value = 90, at = 3, restAt = 9 }
		local state = table.freeze(filling)
		local after, _, staggered = EnemyState.struck(state, 20, false, 3, settings, 2)
		assert(not staggered and after.stunUntil == 2.2, "stuns chained")
		assert((after.stagger :: any).value == STAGGER.max - 1, "the meter was not kept")
		local later, _, now_ = EnemyState.struck(after, 5, false, 4.5, settings, 2)
		assert(now_ and later.stunUntil == 4.5 + STAGGER.stunTime, "the stun was lost")
	end,
	["stun: not on the way home, nor when defeated"] = function()
		local home = returning()
		assert(EnemyState.stun(home, 2, 0.8, 2, SETTINGS) == home, "stunned on the way home")
		local dead = EnemyState.defeat(chasing(), 1)
		assert(EnemyState.stun(dead, 2, 0.8, 2, SETTINGS) == dead, "stunned when defeated")
	end,
	["parry: no stun, it faces its target and its meter fills"] = function()
		local settings = fighter()
		local parried, staggered = EnemyState.parried(near5(EnemyState.new(settings), 0, settings), 1, 1.1, settings, 2)
		assert(not staggered and parried.stunUntil == nil, "stunned at once")
		assert(EnemyState.action(parried, look(1.5, {}), settings) == "face", "expected it to stand facing")
		assert((parried.stagger :: any).value == 45, "no meter")
		local again = EnemyState.parried(parried, 1.5, 1.1, settings, 2)
		local third, now_ = EnemyState.parried(again, 2, 1.1, settings, 2)
		assert(now_ and third.stunUntil == 2 + STAGGER.stunTime, "a full meter did not stun")
	end,
	["charge: no stun, a recovery and a bigger fill, then a hit fills the meter"] = function()
		local settings = fighter()
		local after, _, staggered =
			EnemyState.struck(near5(EnemyState.new(settings), 0, settings), 50, false, 1, settings, 2, 1.1)
		assert(not staggered and after.stunUntil == nil and after.flinchUntil == 2.1, "unexpected")
		assert((after.stagger :: any).value == 90, "no bigger fill")
		local next_, _, full = EnemyState.struck(after, 20, false, 1.6, settings, 2)
		assert(full and next_.stunUntil == 1.6 + STAGGER.stunTime, "no stun")
	end,
	["charge: its two hits fill what one did, and neither stuns"] = function()
		local settings = fighter()
		local state = near5(EnemyState.new(settings), 0, settings)
		local first, _, one = EnemyState.struck(state, 20, false, 1, settings, 2, 1.1, 0.4)
		local second, _, two = EnemyState.struck(first, 30, false, 1.3, settings, 2, 1.1, 0.6)
		assert(not one and not two and second.stunUntil == nil, "stunned")
		assert(math.abs((second.stagger :: any).value - 90) < 1e-9, "the wrong fill")
		assert(math.abs((second.flinchUntil or 0) - 2.4) < 1e-9, "the recovery counts from the second")
	end,
	["charge: a swing the blow did not stop goes on"] = function()
		local settings = fighter()
		local state = swinging()
		local after = EnemyState.struck(state, 50, false, 10.5, settings, 2, 1.1)
		assert(after.swing == state.swing and after.mode == "swing", "the swing was lost")
	end,
	["stun: a heavy hit in a recovery does not shorten it"] = function()
		local parried = EnemyState.parried(chasing(), 1, 1.1)
		local stunned = EnemyState.stun(parried, 1.05, 0.8, 2, SETTINGS)
		assert(stunned.stunUntil == 1.85 and stunned.flinchUntil == 2.1, "cut short")
	end,
	["stun: a broken guard stuns"] = function()
		local settings = fighter()
		local broken = guarding(settings, 0.3)
		for index = 1, 3 do
			broken = EnemyState.struck(broken, 25, true, 5.1 + index * 0.1, settings, 2)
		end
		assert(math.abs((broken.stunUntil or 0) - (5.4 + STAGGER.stunTime)) < 1e-9, "a broken guard does not stun")
	end,
	["finisher: only a stun from the meter counts as broken"] = function()
		local heavy = EnemyState.stun(chasing(), 1, 0.8, 2, SETTINGS)
		assert(heavy.stunUntil and not heavy.brokenUntil, "a heavy hit broke it")
		local settings = fighter()
		local broken = guarding(settings, 0.3)
		for index = 1, 3 do
			broken = EnemyState.struck(broken, 25, true, 5.1 + index * 0.1, settings, 2)
		end
		assert(broken.brokenUntil == broken.stunUntil, "a broken guard is not broken")
	end,
	["finisher: it is held, hurt by nothing else, and then defeated"] = function()
		local held = EnemyState.finish(swinging(), 10.2, 1.5)
		assert(held.mode == "flinch" and not held.swing, "its swing goes on")
		assert(EnemyState.isBeingFinished(held, 11) and not held.brokenUntil, "not held")
		assert(EnemyState.damage(held, 50, 11, SETTINGS) == held, "it was hurt")
		assert(EnemyState.parried(held, 11, 1.1) == held, "a parry changed it")
		assert(EnemyState.defeat(held, 11.4).mode == "defeated", "not defeated")
	end,
	["finisher: one that is not completed wears off"] = function()
		local held = EnemyState.finish(chasing(), 10, 1.5)
		assert(not EnemyState.isBeingFinished(held, 11.5), "wrong")
		assert(EnemyState.damage(held, 10, 11.6, SETTINGS).health == 90, "wrong")
	end,
}
