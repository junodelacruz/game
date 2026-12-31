--!strict
-- What one enemy is doing: its mode, health, target and swing. Plain values only, so it can be tested without Roblox.
-- A state is never edited. A change makes a new one, and no change returns the same table.
--
-- idle -> chase <-> swing, then return -> idle once it gives up. Damage can defeat it in any of them except return.
local EnemySwing = require("./EnemySwing")
local Perception = require("./Perception")
local TargetChoice = require("./TargetChoice")

local EnemyState = {}

export type TargetId = TargetChoice.TargetId
export type Mode = "idle" | "chase" | "swing" | "return" | "defeated"

export type State = {
	mode: Mode,
	health: number,
	target: TargetId?, -- the one player it keeps in combat; can be nil during a swing, if the target died
	swing: EnemySwing.Swing?, -- set exactly while swinging
	nextSwingAt: number?, -- no swing starts before this
	returningSince: number?, -- set exactly while returning
	defeatedAt: number?, -- set exactly while defeated
}

-- What the body does: stand at home, go to the target, stand and face the target, face the swing's aim, go home
export type Action = "stand" | "chase" | "face" | "swing" | "home"

-- An enemy type; see shared/Enemy/Types
export type Settings = {
	maxHealth: number,
	leashDistance: number,
	respawnDelay: number,
	sight: Perception.Sight,
	attack: EnemySwing.Attack,
}

export type Home = {
	arrivalRadius: number, -- how near its home counts as there
	returnTimeout: number, -- from turning back until it is put there
}

-- What the enemy can tell about the world right now
export type View = {
	now: number,
	homeDistance: number, -- from where it is to its home
	facingX: number, -- where it faces, one long
	facingZ: number,
	players: { TargetChoice.Candidate }, -- every living player, near or not
	hasLineOfSight: (id: TargetId) -> boolean, -- only called when the answer matters
}

local NOBODY: { TargetId } = table.freeze({})

local function make(state: State): State
	return table.freeze(state)
end

function EnemyState.new(settings: Settings): State
	return make({ mode = "idle", health = settings.maxHealth })
end

local function chooseTarget(state: State, view: View, settings: Settings): TargetChoice.Candidate?
	if view.homeDistance > settings.leashDistance then
		return nil
	end
	return TargetChoice.choose(state.target, view.players, function(player)
		return Perception.notices(
			player.dx,
			player.dy,
			player.dz,
			view.facingX,
			view.facingZ,
			settings.sight,
			function()
				return view.hasLineOfSight(player.id)
			end
		)
	end)
end

-- Near enough to swing at, with no wall in between. Standing still any sooner would leave it stuck behind the wall.
local function canReach(target: TargetChoice.Candidate, view: View, settings: Settings): boolean
	return EnemySwing.isClose(target.dx, target.dy, target.dz, settings.attack) and view.hasLineOfSight(target.id)
end

-- With a target it goes after them, without one it goes home
local function chaseOrReturn(state: State, target: TargetId?, nextSwingAt: number?, now: number): State
	return make({
		mode = if target then "chase" else "return",
		health = state.health,
		target = target,
		nextSwingAt = nextSwingAt,
		returningSince = if target then nil else now,
	})
end

local function updateSwing(
	state: State,
	swing: EnemySwing.Swing,
	target: TargetId?,
	view: View,
	settings: Settings
): (State, { TargetId })
	local attack = settings.attack
	local updated = EnemySwing.update(swing, view.now, attack)
	local hits = NOBODY
	if updated ~= swing then
		hits = {}
		for _, player in view.players do
			local inside = EnemySwing.hits(updated, player.dx, player.dy, player.dz, attack)
			if inside and view.hasLineOfSight(player.id) then
				table.insert(hits, player.id)
			end
		end
	end

	if EnemySwing.isOver(updated, view.now, attack) then
		return chaseOrReturn(state, target, EnemySwing.nextAt(updated, attack), view.now), hits
	end
	if updated == swing and target == state.target then
		return state, hits
	end
	return make({ mode = "swing", health = state.health, target = target, swing = updated }), hits
end

-- Brings a living enemy up to date. Also returns the players its swing hits now, each to be damaged once.
function EnemyState.update(state: State, view: View, settings: Settings, home: Home): (State, { TargetId })
	if state.mode == "defeated" then
		return state, NOBODY
	end
	if state.returningSince then
		if view.homeDistance <= home.arrivalRadius or view.now >= state.returningSince + home.returnTimeout then
			return make({ mode = "idle", health = settings.maxHealth, nextSwingAt = state.nextSwingAt }), NOBODY
		end
		return state, NOBODY
	end

	local target = chooseTarget(state, view, settings)
	local id = target and target.id
	if state.swing then
		return updateSwing(state, state.swing, id, view, settings)
	end
	if not target then
		return if state.mode == "idle" then state else chaseOrReturn(state, nil, state.nextSwingAt, view.now), NOBODY
	end

	local rested = not state.nextSwingAt or view.now >= state.nextSwingAt
	if state.mode == "chase" and rested and canReach(target, view, settings) then
		local swing = EnemySwing.start(target.dx, target.dz, view.facingX, view.facingZ, view.now)
		return make({ mode = "swing", health = state.health, target = id, swing = swing }), NOBODY
	end
	if state.mode == "chase" and id == state.target then
		return state, NOBODY
	end
	return chaseOrReturn(state, id, state.nextSwingAt, view.now), NOBODY
end

-- A defeated enemy is as new once its delay is over
function EnemyState.respawn(state: State, now: number, settings: Settings): State
	if state.defeatedAt and now >= state.defeatedAt + settings.respawnDelay then
		return EnemyState.new(settings)
	end
	return state
end

-- What the body has to do now. view is the one the state was updated with.
function EnemyState.action(state: State, view: View, settings: Settings): Action
	if state.mode == "swing" then
		return "swing"
	elseif state.mode == "return" then
		return "home"
	elseif state.mode == "chase" then
		local target = TargetChoice.find(state.target, view.players)
		return if target and canReach(target, view, settings) then "face" else "chase"
	end
	return "stand"
end

-- Did it get home by running out of time, so that it has to be put there?
function EnemyState.teleportsHome(before: State, after: State, homeDistance: number, home: Home): boolean
	return before.mode == "return" and after.mode == "idle" and homeDistance > home.arrivalRadius
end

-- It loses its target and its swing, so that never lands. Also for a body that is lost, such as one that fell off the
-- map, which nothing protects from.
function EnemyState.defeat(state: State, now: number): State
	if state.mode == "defeated" then
		return state
	end
	return make({ mode = "defeated", health = 0, defeatedAt = now })
end

-- At 0 health it is defeated. Nothing hurts it once it is, nor on its way home, where it does not fight back.
function EnemyState.damage(state: State, amount: number, now: number): State
	if state.mode == "defeated" or state.mode == "return" or not (amount > 0) then
		return state
	end
	local health = math.max(0, state.health - amount)
	if health == 0 then
		return EnemyState.defeat(state, now)
	end
	local damaged = table.clone(state)
	damaged.health = health
	return make(damaged)
end

-- A defeated enemy stays visible for a moment, then is gone until it respawns
function EnemyState.isVisible(state: State, now: number, defeatedVisibleTime: number): boolean
	return not state.defeatedAt or now < state.defeatedAt + defeatedVisibleTime
end

-- The player whose combat source goes off and the one whose goes on. Both are nil when the target is the same.
function EnemyState.targetChange(before: State, after: State): (TargetId?, TargetId?)
	if before.target == after.target then
		return nil, nil
	end
	return before.target, after.target
end

return EnemyState
