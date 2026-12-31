--!strict
-- What one enemy is doing: its mode, health, target and swing. Plain values only, so it can be tested without Roblox.
-- A state is never edited. A change makes a new one, and no change returns the same table.
--
-- idle -> chase <-> swing, then return -> idle once it gives up. A hit can stop it for a moment, in flinch. Damage can
-- defeat it in any of them except return.
--
-- With a detection meter (see Detection) noticing takes time: idle -> suspicious -> investigate -> chase, and an enemy
-- that loses its target goes to search before it returns.
local Detection = require("./Detection")
local EnemySwing = require("./EnemySwing")
local Perception = require("./Perception")
local TargetChoice = require("./TargetChoice")

local EnemyState = {}

export type TargetId = TargetChoice.TargetId
export type Mode =
	"idle"
	| "suspicious"
	| "investigate"
	| "chase"
	| "swing"
	| "flinch"
	| "search"
	| "return"
	| "defeated"
export type Point = { x: number, y: number, z: number }

export type State = {
	mode: Mode,
	health: number,
	target: TargetId?, -- the one player it keeps in combat; can be nil during a swing, if the target died
	swing: EnemySwing.Swing?, -- set exactly while swinging
	nextSwingAt: number?, -- no swing starts before this
	flinchUntil: number?, -- set exactly while flinching
	flinchImmuneUntil: number?, -- no flinch starts before this
	openUntil: number?, -- until then a hit brings a counter; set as a swing ends, only with swing.counter
	punished: boolean?, -- it was hit while open, so its next swing is the counter
	returningSince: number?, -- set exactly while returning
	defeatedAt: number?, -- set exactly while defeated
	-- Only with a detection meter:
	meter: number?, -- from 0 to 1; nil is 0
	lastSeen: Point?, -- where it last saw or heard somebody
	lookUntil: number?, -- it has got to lastSeen and looks around until then
	giveUpAt: number?, -- when it stops investigating or searching, even if it never got there
	wary: boolean?, -- walking home from a look around, so it still notices players and can be hurt
}

-- What the body does: stand at home, go to the target, stand and face the target, face the swing's aim, go home.
-- A flinching body faces its target too. With a detection meter it also turns to what it noticed (watch), goes there
-- (goSee) and looks around (look).
export type Action = "stand" | "chase" | "face" | "swing" | "home" | "watch" | "goSee" | "look"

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
	-- Where it is, and the seconds since it last decided; only a detection meter needs them
	x: number?,
	y: number?,
	z: number?,
	deltaTime: number?,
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
		meter = if target then state.meter else nil,
		lastSeen = if target then state.lastSeen else nil,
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
	local chasing = target ~= nil
		and EnemySwing.chases(
			swing,
			view.now,
			target.dx,
			target.dy,
			target.dz,
			target.rolledAgo,
			attack,
			settings.swing
		)
	local updated = EnemySwing.update(swing, view.now, dx, dz, attack, settings.swing, chasing)
	local id = if target then target.id else nil
	local hits = NOBODY
	if updated.landed and not swing.landed then
		hits = {}
		for _, player in view.players do
			local inside = EnemySwing.hits(updated, player.dx, player.dy, player.dz, attack)
				or EnemySwing.catches(player.dx, player.dy, player.dz, player.rolledAgo, attack)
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
		local after = chaseOrReturn(state, id, nextAt, view.now)
		local counter = settings.swing.counter
		if not counter or not id then
			return after, hits
		end
		-- The player's turn: hits do not stop it, and the first one is answered
		local open = table.clone(after)
		open.openUntil = view.now + counter.window
		open.flinchImmuneUntil = math.max(open.openUntil :: number, after.flinchImmuneUntil or 0)
		if state.punished then
			open.punished, open.nextSwingAt = true, view.now
		end
		return make(open), hits
	end
	if updated == swing and id == state.target then
		return state, hits
	end
	local swinging = table.clone(state)
	swinging.target = id
	swinging.swing = updated
	return make(swinging), hits
end

-- An enemy that notices players at once
local function updateInstant(state: State, view: View, settings: Settings, home: Home): (State, { TargetId })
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
		local swing = if state.punished and settings.swing.counter
			then EnemySwing.counter(target.dx, target.dz, view.facingX, view.facingZ, view.now, settings.swing)
			else EnemySwing.start(
				settings.combos,
				target.dx,
				target.dz,
				view.facingX,
				view.facingZ,
				view.now,
				settings.swing,
				view.random,
				settings.attacks
			)
		return make({
			mode = "swing",
			health = state.health,
			target = id,
			swing = swing,
			flinchImmuneUntil = state.flinchImmuneUntil,
			meter = state.meter,
			lastSeen = state.lastSeen,
		}),
			NOBODY
	end
	if state.mode == "chase" and id == state.target then
		return state, NOBODY
	end
	return chaseOrReturn(state, id, state.nextSwingAt, view.now), NOBODY
end

local function pointOf(view: View, player: TargetChoice.Candidate): Point
	return { x = (view.x or 0) + player.dx, y = (view.y or 0) + player.dy, z = (view.z or 0) + player.dz }
end

local function samePoint(a: Point?, b: Point?): boolean
	if not a or not b then
		return a == b
	end
	return a.x == b.x and a.y == b.y and a.z == b.z
end

-- An alerted enemy: keeps track of its target, fights as always, and searches once it has lost them
local function updateAlerted(
	state: State,
	view: View,
	settings: Settings,
	home: Home,
	rules: Detection.Rules
): (State, { TargetId })
	local target = chooseTarget(state, view, settings)
	local noted = state
	if target then
		local sensed =
			Detection.sense({ target }, view.facingX, view.facingZ, settings.sight, rules, view.hasLineOfSight)
		local seen = sensed.seen ~= nil
		local heard = sensed.ran ~= nil or sensed.fought ~= nil
		local meter = Detection.hold(state.meter or 0, seen, heard, view.deltaTime or 0, rules)
		local lastSeen = if seen or heard or not state.lastSeen then pointOf(view, target) else state.lastSeen
		if meter ~= state.meter or not samePoint(lastSeen, state.lastSeen) then
			local changed = table.clone(state)
			changed.meter, changed.lastSeen = meter, lastSeen
			noted = make(changed)
		end
	end

	local after, hits = updateInstant(noted, view, settings, home)
	if after.mode == "chase" and (after.meter or 0) <= 0 then
		local searching = table.clone(after)
		searching.mode = "search"
		searching.meter = rules.investigateAt
		searching.lookUntil = nil
		searching.giveUpAt = view.now + rules.search.timeout
		return make(searching), hits
	end
	return after, hits
end

local function isThere(view: View, point: Point, rules: Detection.Rules): boolean
	local dx, dz = point.x - (view.x or 0), point.z - (view.z or 0)
	return math.sqrt(dx * dx + dz * dz) <= rules.arrivalRadius
end

-- Stops looking and walks home, still watching out
local function calmDown(state: State, now: number): State
	return make({
		mode = "return",
		health = state.health,
		nextSwingAt = state.nextSwingAt,
		flinchImmuneUntil = state.flinchImmuneUntil,
		returningSince = now,
		wary = true,
	})
end

-- An enemy that has not found anybody: it fills its meter, looks into what it noticed and gives up again
local function updateUnalerted(state: State, view: View, settings: Settings, home: Home, rules: Detection.Rules): State
	local atHome = view.homeDistance <= home.arrivalRadius
	local leashed = view.homeDistance > settings.leashDistance
	if state.returningSince then
		if atHome or view.now >= state.returningSince + home.returnTimeout then
			return make({ mode = "idle", health = settings.maxHealth, nextSwingAt = state.nextSwingAt })
		end
		if not state.wary then
			return state
		end
	end
	if state.flinchUntil then
		if view.now < state.flinchUntil then
			return state
		end
		-- Hit by something that nobody can be named for
		local after = table.clone(state)
		after.flinchUntil = nil
		if atHome then
			after.mode = "idle"
			return make(after)
		end
		return calmDown(state, view.now)
	end
	-- The one it was searching for has died or left
	if state.target and not TargetChoice.find(state.target, view.players) then
		return calmDown(state, view.now)
	end
	local looking = state.mode == "investigate" or state.mode == "search"
	if leashed then
		return if state.returningSince then state else chaseOrReturn(state, nil, state.nextSwingAt, view.now)
	end

	local floor = if looking then rules.suspiciousAt else 0
	local sensed = Detection.sense(view.players, view.facingX, view.facingZ, settings.sight, rules, view.hasLineOfSight)
	local before = state.meter or 0
	local meter = Detection.step(before, sensed, view.deltaTime or 0, rules, floor)
	local source = sensed.seen or sensed.fought or sensed.ran

	local seen = sensed.seen
	if seen and meter >= 1 then
		return make({
			mode = "chase",
			health = state.health,
			target = seen.id,
			nextSwingAt = state.nextSwingAt,
			flinchImmuneUntil = state.flinchImmuneUntil,
			meter = 1,
			lastSeen = pointOf(view, seen),
		})
	end

	local mode: Mode = state.mode
	if mode ~= "search" and meter >= rules.investigateAt then
		mode = "investigate"
	elseif (mode == "idle" or mode == "return") and meter >= rules.suspiciousAt then
		mode = "suspicious"
	elseif mode == "suspicious" and meter <= 0 then
		if not atHome then
			return calmDown(state, view.now)
		end
		mode = "idle"
	end

	local lastSeen = state.lastSeen
	local lookUntil, giveUpAt = state.lookUntil, state.giveUpAt
	local limits = if mode == "search" then rules.search else rules.investigate
	if source and meter >= rules.suspiciousAt then
		lastSeen = pointOf(view, source)
		-- Something new to look into
		lookUntil, giveUpAt = nil, view.now + limits.timeout
	end
	if mode == "investigate" or mode == "search" then
		giveUpAt = giveUpAt or view.now + limits.timeout
		-- Not while it can see somebody, because looking around would turn it away from them
		if not lookUntil and not seen and lastSeen and isThere(view, lastSeen, rules) then
			lookUntil = view.now + limits.lookTime
		end
		if view.now >= (giveUpAt :: number) or (lookUntil and view.now >= lookUntil) then
			return calmDown(state, view.now)
		end
	end

	local unchanged = mode == state.mode
		and meter == before
		and lookUntil == state.lookUntil
		and giveUpAt == state.giveUpAt
		and samePoint(lastSeen, state.lastSeen)
	if unchanged then
		return state
	end
	local after = table.clone(state)
	after.mode, after.meter, after.lastSeen = mode, meter, lastSeen
	after.lookUntil, after.giveUpAt = lookUntil, giveUpAt
	if mode == "suspicious" or mode == "investigate" then
		after.returningSince, after.wary = nil, nil
	end
	return make(after)
end

-- Brings a living enemy up to date. Also returns the players its swing hits now, each to be damaged once. Without
-- detection rules, or with their instant switch on, it notices players at once.
function EnemyState.update(
	state: State,
	view: View,
	settings: Settings,
	home: Home,
	detection: Detection.Rules?
): (State, { TargetId })
	if state.mode == "defeated" then
		return state, NOBODY
	end
	if not detection or detection.instant then
		return updateInstant(state, view, settings, home)
	end
	local mode = state.mode
	if mode == "swing" or (state.target and (mode == "chase" or mode == "flinch")) then
		return updateAlerted(state, view, settings, home, detection)
	end
	return updateUnalerted(state, view, settings, home, detection), NOBODY
end

-- It now knows where this player is, as when they hit it. Does nothing without a detection meter.
function EnemyState.alert(state: State, id: TargetId, at: Point, detection: Detection.Rules?): State
	if
		not detection
		or detection.instant
		or state.mode == "defeated"
		or (state.mode == "return" and not state.wary)
	then
		return state
	end
	local mode = state.mode
	local alerted = mode == "swing" or (state.target ~= nil and (mode == "chase" or mode == "flinch"))
	local after = table.clone(state)
	after.target = if alerted then state.target else id
	after.mode = if mode == "swing" or mode == "flinch" then mode else "chase"
	after.meter, after.lastSeen = 1, at
	after.lookUntil, after.giveUpAt, after.returningSince, after.wary = nil, nil, nil, nil
	return make(after)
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
	elseif state.mode == "suspicious" then
		return "watch"
	elseif state.mode == "investigate" or state.mode == "search" then
		return if state.lookUntil then "look" else "goSee"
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

-- A hit stops it unless it has just flinched, or its swing cannot be stopped: a heavy attack, one that has locked, a
-- counter, or a follow-up in a combo
local function flinches(state: State, now: number, settings: Settings): boolean
	if state.flinchImmuneUntil and now < state.flinchImmuneUntil then
		return false
	end
	local swing = state.swing
	if not swing then
		return true
	elseif swing.counter or swing.step > 1 then
		return false
	end
	local attack = EnemySwing.attackOf(swing, settings.attacks, settings.swing)
	return attack.flinchable and now < EnemySwing.hitAt(swing, attack) - settings.swing.lockTime
end

-- At 0 health it is defeated. Nothing hurts it once it is, nor on its way home, where it does not fight back.
function EnemyState.damage(state: State, amount: number, now: number, settings: Settings): State
	if state.mode == "defeated" or (state.mode == "return" and not state.wary) or not (amount > 0) then
		return state
	end
	local health = math.max(0, state.health - amount)
	if health == 0 then
		return EnemyState.defeat(state, now)
	end
	local damaged = table.clone(state)
	damaged.health = health
	-- Hit just after its own attack, in its recovery or soon after: it answers with a counter
	local swing = state.swing
	if settings.swing.counter then
		if swing and swing.landed and not EnemySwing.hasNext(swing) then
			damaged.punished = true
		elseif state.mode == "chase" and state.openUntil and now < state.openUntil then
			damaged.punished = true
			damaged.nextSwingAt = math.min(state.nextSwingAt or now, now)
		end
	end
	if flinches(state, now, settings) then
		damaged.mode = "flinch"
		damaged.swing = nil
		damaged.flinchUntil = now + settings.flinch.duration
		damaged.flinchImmuneUntil = now + settings.flinch.duration + settings.flinch.immunity
		damaged.returningSince, damaged.wary = nil, nil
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
	staggered.openUntil, staggered.punished = nil, nil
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
