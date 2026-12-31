--!strict
local EnemyState = require("./EnemyState")

local SETTINGS = {
	maxHealth = 100,
	leashDistance = 60,
	respawnDelay = 10,
	sight = { range = 35, halfAngle = 60, closeRange = 10 },
	attack = {
		startDistance = 6,
		hit = { range = 7, halfAngle = 50, maxHeight = 4 },
		windUp = 0.6,
		duration = 1.1,
		pause = 1,
	},
}
local ARRIVAL = 2

type Player = { id: number, dx: number, dy: number, dz: number }

-- A player this far ahead of the enemy, which faces -Z
local function ahead(id: number, distance: number): Player
	return { id = id, dx = 0, dy = 0, dz = -distance }
end

local function update(
	state: EnemyState.State,
	now: number,
	players: { Player },
	homeDistance: number?,
	hidden: boolean?
): (EnemyState.State, { number })
	return EnemyState.update(state, {
		now = now,
		homeDistance = homeDistance or 0,
		facingX = 0,
		facingZ = -1,
		players = players,
		hasLineOfSight = function()
			return not hidden
		end,
	}, SETTINGS, ARRIVAL)
end

-- Chasing player 1 since time 0
local function chasing(): EnemyState.State
	return (update(EnemyState.new(SETTINGS), 0, { ahead(1, 20) }))
end

-- Swinging at player 1 since time 10, so it lands at 10.6 and is over at 11.1
local function swinging(): EnemyState.State
	return (update(chasing(), 10, { ahead(1, 5) }))
end

local function returning(): EnemyState.State
	return (update(chasing(), 1, {}, 30))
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
		assert(early == state and #earlyHits == 0, "too early")
		local landed, hits = update(state, 10.6, { ahead(1, 5) })
		assert(#hits == 1 and hits[1] == 1, "expected a hit")
		local after, again = update(landed, 10.7, { ahead(1, 5) })
		assert(after == landed and #again == 0, "must not land twice")
	end,
	["swing: misses a target that stepped out, and does not turn after it"] = function()
		for _, player in { ahead(1, 7.01), { id = 1, dx = 5, dy = 0, dz = 0 } } do
			local state, hits = update(swinging(), 10.6, { player })
			assert(#hits == 0, "expected a miss")
			local swing = assert(state.swing, "expected a swing")
			assert(swing.aimX == 0 and swing.aimZ == -1, "the aim moved")
		end
	end,
	["swing: hits everybody in reach"] = function()
		local _, hits = update(swinging(), 10.6, { ahead(1, 5), ahead(2, 7), ahead(3, 8) })
		assert(table.concat(hits, " ") == "1 2", `hit {table.concat(hits, " ")}`)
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
	["swing: a late update still lands it before it ends"] = function()
		local state, hits = update(swinging(), 15, { ahead(1, 5) })
		expectMode(state, "chase")
		assert(#hits == 1, "expected a hit")
	end,
	["swing: a target dying in the wind-up is let go at once, but the swing goes on"] = function()
		local state = update(swinging(), 10.3, {})
		expectMode(state, "swing")
		assert(state.target == nil, "expected no target")
		local landed, hits = update(state, 10.6, { ahead(2, 7) }, 0, true)
		assert(#hits == 1 and hits[1] == 2, "expected to hit who is there now")
		expectMode(update(landed, 11.1, {}), "return")
	end,
	["swing: a target dying in the wind-up makes way for another noticed player"] = function()
		local state = update(swinging(), 10.3, { ahead(2, 20) })
		expectMode(state, "swing")
		assert(state.target == 2, "expected the other player")
		assert((state.swing :: any).startedAt == 10, "expected the same swing")
	end,
	["return: ignores players until it is home, then is idle at full health"] = function()
		local state = EnemyState.damage(returning(), 40, 2)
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
	["damage: lowers health and changes nothing else"] = function()
		local before = swinging()
		local state = EnemyState.damage(before, 30, 10.2)
		assert(state.health == 70 and before.health == 100, "wrong health")
		assert(state.mode == "swing" and state.swing == before.swing and state.target == 1, "expected the same swing")
	end,
	["damage: nothing, less than nothing and NaN do nothing"] = function()
		local state = chasing()
		for _, amount in { 0, -5, 0 / 0 } do
			assert(EnemyState.damage(state, amount, 1) == state, `damaged by {amount}`)
		end
	end,
	["damage: while returning home it can be hurt and defeated"] = function()
		local state = EnemyState.damage(returning(), 40, 2)
		expectMode(state, "return")
		assert(state.health == 60, "expected damage")
		expectMode(EnemyState.damage(state, 60, 2), "defeated")
	end,
	["defeat: at 0 health, and only once"] = function()
		local state = EnemyState.damage(chasing(), 99, 5)
		expectMode(state, "chase")
		state = EnemyState.damage(state, 20, 5)
		expectMode(state, "defeated")
		assert(state.health == 0 and state.target == nil, "expected no health and no target")
		assert(EnemyState.damage(state, 20, 6) == state, "expected no more damage")
	end,
	["defeat: cancels a swing"] = function()
		local state = EnemyState.damage(swinging(), 100, 10.5)
		assert(state.swing == nil, "expected no swing")
		local after, hits = update(state, 10.6, { ahead(1, 5) })
		assert(after == state and #hits == 0, "expected no hit")
	end,
	["respawn: after the delay, as new"] = function()
		local state = EnemyState.damage(swinging(), 100, 20)
		assert(update(state, 29.99, { ahead(1, 5) }) == state, "too soon")
		local fresh = update(state, 30, { ahead(1, 5) })
		expectMode(fresh, "idle")
		assert(fresh.health == 100 and fresh.nextSwingAt == nil and fresh.defeatedAt == nil, "expected a fresh state")
	end,
	["isVisible: a defeated enemy stays for a moment"] = function()
		local state = chasing()
		assert(EnemyState.isVisible(state, 100, 1), "alive")
		state = EnemyState.damage(state, 100, 20)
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
		expectChange(state, EnemyState.damage(state, 100, 1), 1, nil)
	end,
	["two enemies on one player do not affect each other"] = function()
		local players = { ahead(1, 5) }
		local first, second = swinging(), swinging()
		first = EnemyState.damage(first, 100, 10.5)
		local after, hits = update(second, 10.6, players)
		assert(first.target == nil and after.target == 1, "expected only the second to keep its target")
		assert(#hits == 1 and after.health == 100, "expected the second to hit, unhurt")
	end,
}
