--!strict
-- What one enemy is doing: its mode, health, target and swing. Plain values only, so it can be tested without Roblox.
-- A state is never edited. A change makes a new one, and no change returns the same table.
--
-- idle -> chase <-> swing, then return -> idle once it gives up. A hit can stop it for a moment, in flinch. Damage can
-- defeat it in any of them except return.
local EnemySwing = require("./EnemySwing")
local Perception = require("./Perception")
local TargetChoice = require("./TargetChoice")

local EnemyState = {}

export type TargetId = TargetChoice.TargetId
export type Mode = "idle" | "chase" | "swing" | "flinch" | "return" | "defeated"

export type State = {
	mode: Mode,
	health: number,
	target: TargetId?, -- the one player it keeps in combat; can be nil during a swing, if the target died
	swing: EnemySwing.Swing?, -- set exactly while swinging
	nextSwingAt: number?, -- no swing starts before this
	flinchUntil: number?, -- set exactly while flinching
	flinchImmuneUntil: number?, -- no flinch starts before this
	returningSince: number?, -- set exactly while returning
	defeatedAt: number?, -- set exactly while defeated
}

-- What the body does: stand at home, go to the target, stand and face the target, face the swing's aim, go home.
-- A flinching body faces its target too.
export type Action = "stand" | "chase" | "face" | "swing" | "home"

-- An enemy type; see shared/Enemy/Types
export type Settings = {
	maxHealth: number,
	leashDistance: number,
	respawnDelay: number,
	sight: Perception.Sight,
	swing: EnemySwing.Rules,
	attacks: { EnemySwing.Attack },
	combos: EnemySwing.Combos,
	flinch: { duration: number, immunity: number },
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
	random: EnemySwing.Random,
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
	local maxHeight = settings.attacks[1].hit.maxHeight
	return EnemySwing.isClose(target.dx, target.dy, target.dz, maxHeight, settings.swing)
		and view.hasLineOfSight(target.id)
end

-- With a target it goes after them, without one it goes home
local function chaseOrReturn(state: State, target: TargetId?, nextSwingAt: number?, now: number): State
	return make({
		mode = if target then "chase" else "return",
		health = state.health,
		target = target,
		nextSwingAt = nextSwingAt,
		flinchImmuneUntil = state.flinchImmuneUntil,
		returningSince = if target then nil else now,
	})
end

local function updateSwing(
	state: State,
	swing: EnemySwing.Swing,
	target: TargetChoice.Candidate?,
	view: View,
	settings: Settings
): (State, { TargetId })
	local attack = EnemySwing.attackOf(swing, settings.attacks, settings.swing)
	local dx, dz = if target then target.dx else nil, if target then target.dz else nil
	local updated = EnemySwing.update(swing, view.now, dx, dz, attack, settings.swing)
	local id = if target then target.id else nil
	local hits = NOBODY
	if updated.landed and not swing.landed then
		hits = {}
		for _, player in view.players do
			local inside = EnemySwing.hits(updated, player.dx, player.dy, player.dz, attack)
			if inside and view.hasLineOfSight(player.id) then
				table.insert(hits, player.id)
			end
		end
	end

	-- Only a swing that had already landed goes on to the next, so that one update never both lands and replaces it
	if swing.landed and EnemySwing.linkDue(updated, view.now, attack, settings.swing) then
		local reaches = target ~= nil
			and EnemySwing.canFollow(target.dx, target.dy, target.dz, attack.hit.maxHeight, settings.swing)
			and view.hasLineOfSight(target.id)
		if target and reaches then
			local following = table.clone(state)
			following.target = id
			following.swing = EnemySwing.follow(updated, target.dx, target.dz, view.now, settings.swing, view.random)
			return make(following), hits
		end
		updated = EnemySwing.endCombo(updated)
	end

	if not EnemySwing.hasNext(updated) and EnemySwing.isOver(updated, view.now, attack) then
		local nextAt = EnemySwing.nextAt(updated, attack, settings.swing, view.random)
		return chaseOrReturn(state, id, nextAt, view.now), hits
	end
	if updated == swing and id == state.target then
		return state, hits
	end
	local swinging = table.clone(state)
	swinging.target = id
	swinging.swing = updated
	return make(swinging), hits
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
		return updateSwing(state, state.swing, target, view, settings)
	end
	if state.flinchUntil then
		if view.now < state.flinchUntil then
			return state, NOBODY
		end
		-- One hit from out of sight while it stood at home does not send it anywhere
		if not target and not state.target and view.homeDistance <= home.arrivalRadius then
			local idle = table.clone(state)
			idle.mode, idle.flinchUntil = "idle", nil
			return make(idle), NOBODY
		end
		return chaseOrReturn(state, id, state.nextSwingAt, view.now), NOBODY
	end
	if not target then
		return if state.mode == "idle" then state else chaseOrReturn(state, nil, state.nextSwingAt, view.now), NOBODY
	end

	local rested = not state.nextSwingAt or view.now >= state.nextSwingAt
	if state.mode == "chase" and rested and canReach(target, view, settings) then
		local swing = EnemySwing.start(
			settings.combos,
			target.dx,
			target.dz,
			view.facingX,
			view.facingZ,
			view.now,
			settings.swing,
			view.random
		)
		return make({
			mode = "swing",
			health = state.health,
			target = id,
			swing = swing,
			flinchImmuneUntil = state.flinchImmuneUntil,
		}),
			NOBODY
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
	elseif state.mode == "flinch" then
		return "face"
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

-- A hit stops it unless it has just flinched, or its swing cannot be stopped: a heavy attack, or one that has locked
local function flinches(state: State, now: number, settings: Settings): boolean
	if state.flinchImmuneUntil and now < state.flinchImmuneUntil then
		return false
	end
	local swing = state.swing
	if not swing then
		return true
	end
	local attack = EnemySwing.attackOf(swing, settings.attacks, settings.swing)
	return attack.flinchable and now < EnemySwing.hitAt(swing, attack) - settings.swing.lockTime
end

-- At 0 health it is defeated. Nothing hurts it once it is, nor on its way home, where it does not fight back.
function EnemyState.damage(state: State, amount: number, now: number, settings: Settings): State
	if state.mode == "defeated" or state.mode == "return" or not (amount > 0) then
		return state
	end
	local health = math.max(0, state.health - amount)
	if health == 0 then
		return EnemyState.defeat(state, now)
	end
	local damaged = table.clone(state)
	damaged.health = health
	if flinches(state, now, settings) then
		damaged.mode = "flinch"
		damaged.swing = nil
		damaged.flinchUntil = now + settings.flinch.duration
		damaged.flinchImmuneUntil = now + settings.flinch.duration + settings.flinch.immunity
	end
	return make(damaged)
end

-- Its blow was parried: it loses its swing, whatever the attack, and stands helpless for duration. Nothing flinches it
-- meanwhile, which would cut the stagger short.
function EnemyState.parried(state: State, now: number, duration: number): State
	if state.mode == "defeated" or state.mode == "return" then
		return state
	end
	local staggered = table.clone(state)
	staggered.mode = "flinch"
	staggered.swing = nil
	staggered.flinchUntil = now + duration
	staggered.flinchImmuneUntil = math.max(now + duration, state.flinchImmuneUntil or 0)
	return make(staggered)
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
