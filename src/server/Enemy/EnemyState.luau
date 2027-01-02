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
local EnemyDodge = require("./EnemyDodge")
local EnemyGuard = require("./EnemyGuard")
local StaggerMeter = require("../Combat/StaggerMeter")
local StunRules = require("../Combat/StunRules")
local EnemySwing = require("./EnemySwing")
local Footwork = require("./Footwork")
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
	stunUntil: number?, -- when the latest stun ends; while flinching until then it can do nothing
	brokenUntil: number?, -- the end of the latest stun that a full stagger meter made, which allows a finisher
	finishing: boolean?, -- a finisher holds it until stunUntil: nothing else hurts it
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
	-- Only for a type with these rules:
	stagger: StaggerMeter.State?,
	guard: EnemyGuard.State?,
	guardFrom: number?, -- no guard or dodge before this: the player's turn after its swing
	dodge: EnemyDodge.State?,
	footwork: Footwork.State?,
}

-- What the body does: stand at home, go to the target, stand and face the target, face the swing's aim, go home.
-- A flinching body faces its target too. With a detection meter it also turns to what it noticed (watch), goes there
-- (goSee) and looks around (look). Fighting, it can also stand behind its guard and circle its target. Stunned, it
-- neither moves nor turns.
export type Action =
	"stunned"
	| "stand"
	| "chase"
	| "face"
	| "swing"
	| "home"
	| "watch"
	| "goSee"
	| "look"
	| "guard"
	| "circle"
	| "dodge"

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
	stagger: StaggerMeter.Rules?, -- without them blows never stagger it
	guard: EnemyGuard.Rules?, -- without them it never guards
	dodge: EnemyDodge.Rules?, -- without them it never dodges
	footwork: Footwork.Rules?, -- without them it attacks as soon as it can
	guardPunish: EnemySwing.Combos?, -- in place of combos against a guard held too long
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
	waiting: boolean?, -- another enemy has the turn to attack its target; see AttackTurns
}

local NOBODY: { TargetId } = table.freeze({})

local function make(state: State): State
	return table.freeze(state)
end

function EnemyState.new(settings: Settings): State
	return make({
		mode = "idle",
		health = settings.maxHealth,
		guard = if settings.guard then EnemyGuard.new() else nil,
		dodge = if settings.dodge then EnemyDodge.new() else nil,
		stagger = if settings.stagger then StaggerMeter.new(0) else nil,
		footwork = if settings.footwork then Footwork.new() else nil,
	})
end

-- Home again after giving up: as new, its guard full, but for the pause between swings
local function backHome(state: State, settings: Settings): State
	local home = table.clone(EnemyState.new(settings))
	home.nextSwingAt = state.nextSwingAt
	return make(home)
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
		stunUntil = state.stunUntil,
		returningSince = if target then nil else now,
		meter = if target then state.meter else nil,
		lastSeen = if target then state.lastSeen else nil,
		stagger = state.stagger,
		guard = state.guard,
		dodge = state.dodge,
		guardFrom = state.guardFrom,
		footwork = state.footwork,
	})
end

-- What follows a swing: it backs off and lowers nothing but its own attack. The player has a moment in which it does not
-- guard, and with a counter a longer one in which a hit is answered.
local function swingOver(state: State, target: TargetId?, nextSwingAt: number, now: number, settings: Settings): State
	local after = table.clone(chaseOrReturn(state, target, nextSwingAt, now))
	if settings.guard then
		after.guardFrom = now + settings.guard.restAfterSwing
	end
	if settings.footwork and after.footwork then
		after.footwork = Footwork.afterSwing(after.footwork, now, settings.footwork)
	end
	local counter = settings.swing.counter
	if counter and target then
		-- The player's turn: hits do not stop it, and the first one is answered
		after.openUntil = now + counter.window
		after.flinchImmuneUntil = math.max(after.openUntil :: number, after.flinchImmuneUntil or 0)
		if state.punished then
			after.punished, after.nextSwingAt = true, now
		end
	end
	return make(after)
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
		return swingOver(state, id, nextAt, view.now, settings), hits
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
			return backHome(state, settings), NOBODY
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
	local guarding = state.guard ~= nil and EnemyGuard.isBusy(state.guard, view.now)
	local rolling = settings.dodge ~= nil
		and state.dodge ~= nil
		and EnemyDodge.isBusy(state.dodge, view.now, settings.dodge)
	-- Out of turn it cannot answer a hit, and owing one would keep it from defending itself
	if view.waiting and state.punished and state.mode == "chase" then
		local dropped = table.clone(state)
		dropped.punished = nil
		state = make(dropped)
	end
	local commit = true
	local opening: Footwork.Opening? = nil
	if settings.footwork and state.footwork and state.mode == "chase" and id == state.target then
		opening = Footwork.openingOf(target, settings.footwork)
		local footwork = Footwork.step(state.footwork, view.now, {
			distance = math.sqrt(target.dx * target.dx + target.dz * target.dz),
			rested = rested,
			opening = opening,
			urgent = state.punished,
			waiting = view.waiting,
		}, settings.footwork, view.random)
		commit = footwork.committed
		if footwork ~= state.footwork then
			local moved = table.clone(state)
			moved.footwork = footwork
			local rules, guard = settings.guard, state.guard
			if rules and guard then
				if footwork.staring and not state.footwork.staring then
					-- Its guard goes up for the stare-off, unless it is still the player's turn
					if not state.guardFrom or view.now >= state.guardFrom then
						moved.guard = EnemyGuard.hold(guard, view.now, footwork.waitUntil :: number, rules)
					end
				elseif state.footwork.staring and not footwork.staring then
					-- It comes down to attack, but not before it has answered a swing that is on its way
					local answer = view.now
					if target.attackedAgo then
						answer += math.max(0, settings.footwork.stareAnswer - target.attackedAgo)
					end
					moved.guard = EnemyGuard.release(guard, view.now, answer, rules)
				end
				guarding = EnemyGuard.isBusy(moved.guard :: EnemyGuard.State, view.now)
			end
			state = make(moved)
		end
	end
	if
		state.mode == "chase"
		and rested
		and commit
		and not view.waiting
		and not guarding
		and not rolling
		and canReach(target, view, settings)
	then
		local combos = if opening == "guard" and settings.guardPunish then settings.guardPunish else settings.combos
		local swing = if state.punished and settings.swing.counter
			then EnemySwing.counter(target.dx, target.dz, view.facingX, view.facingZ, view.now, settings.swing)
			else EnemySwing.start(
				combos,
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
			stunUntil = state.stunUntil,
			meter = state.meter,
			lastSeen = state.lastSeen,
			stagger = state.stagger,
			guard = state.guard,
			dodge = state.dodge,
			footwork = state.footwork,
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
		stunUntil = state.stunUntil,
		returningSince = now,
		wary = true,
		stagger = state.stagger,
		guard = state.guard,
		dodge = state.dodge,
		footwork = state.footwork,
	})
end

-- An enemy that has not found anybody: it fills its meter, looks into what it noticed and gives up again
local function updateUnalerted(state: State, view: View, settings: Settings, home: Home, rules: Detection.Rules): State
	local atHome = view.homeDistance <= home.arrivalRadius
	local leashed = view.homeDistance > settings.leashDistance
	if state.returningSince then
		if atHome or view.now >= state.returningSince + home.returnTimeout then
			return backHome(state, settings)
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
			stunUntil = state.stunUntil,
			meter = 1,
			lastSeen = pointOf(view, seen),
			stagger = state.stagger,
			guard = state.guard,
			dodge = state.dodge,
			footwork = state.footwork,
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

-- Its roll is off, as when a blow gets through
local function stopDodge(state: State, now: number, settings: Settings): State
	local rules, dodge = settings.dodge, state.dodge
	if not rules or not dodge then
		return state
	end
	local cancelled = EnemyDodge.cancel(dodge, now, rules)
	if cancelled == dodge then
		return state
	end
	local after = table.clone(state)
	after.dodge = cancelled
	return make(after)
end

-- Its guard only stops blows while it chases, or comes up as a flinch ends; once it leaves the fight, to search or
-- go home, the guard comes down
local function guardOnlyInAFight(state: State, now: number, settings: Settings): State
	local rules, guard = settings.guard, state.guard
	if not rules or not guard or state.mode == "chase" or state.mode == "flinch" then
		return state
	end
	local lowered = EnemyGuard.lower(guard, now, rules)
	if lowered == guard then
		return state
	end
	local after = table.clone(state)
	after.guard = lowered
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
	local after: State
	local hits = NOBODY
	local mode = state.mode
	if not detection or detection.instant then
		after, hits = updateInstant(state, view, settings, home)
	elseif mode == "swing" or (state.target and (mode == "chase" or mode == "flinch")) then
		after, hits = updateAlerted(state, view, settings, home, detection)
	else
		after = updateUnalerted(state, view, settings, home, detection)
	end
	if after.mode ~= "chase" then
		after = stopDodge(after, view.now, settings)
	end
	return guardOnlyInAFight(after, view.now, settings), hits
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
		return if StunRules.isStunned(state.stunUntil, view.now) then "stunned" else "face"
	elseif state.mode == "suspicious" then
		return "watch"
	elseif state.mode == "investigate" or state.mode == "search" then
		return if state.lookUntil then "look" else "goSee"
	elseif state.mode == "chase" then
		local target = TargetChoice.find(state.target, view.players)
		if state.dodge and settings.dodge and EnemyDodge.isRolling(state.dodge, view.now, settings.dodge) then
			return "dodge"
		end
		if state.guard and EnemyGuard.isUp(state.guard, view.now) then
			return "guard"
		end
		local footwork, rules = state.footwork, settings.footwork
		if footwork and footwork.staring then
			return "face"
		end
		if
			target
			and footwork
			and rules
			and not footwork.committed
			and math.sqrt(target.dx * target.dx + target.dz * target.dz) <= rules.engageRange
			and view.hasLineOfSight(target.id)
		then
			return "circle"
		end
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
	if EnemyState.isBeingFinished(state, now) then
		return state
	end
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
		if settings.guard and state.guard then
			damaged.guard = EnemyGuard.lower(state.guard, now, settings.guard)
		end
		return stopDodge(make(damaged), now, settings)
	end
	return make(damaged)
end

-- It loses its swing, whatever the attack, and cannot attack or guard for duration. Nothing flinches it meanwhile,
-- which would cut that short. Not a stun by itself: see helpless.
local function recover(state: State, now: number, duration: number): State
	local recovering = table.clone(state)
	recovering.mode = "flinch"
	recovering.swing = nil
	local dodge = state.dodge
	if dodge then
		local off = table.clone(dodge)
		off.from = nil
		recovering.dodge = table.freeze(off)
	end
	recovering.openUntil, recovering.punished = nil, nil
	recovering.returningSince, recovering.wary = nil, nil
	local untilTime = math.max(now + duration, state.flinchUntil or 0)
	-- Left open: no guard until it is over
	recovering.flinchUntil, recovering.guardFrom = untilTime, untilTime
	recovering.flinchImmuneUntil = math.max(untilTime, state.flinchImmuneUntil or 0)
	return make(recovering)
end

function EnemyState.isBeingFinished(state: State, now: number): boolean
	return state.finishing == true and state.stunUntil ~= nil and now < state.stunUntil
end

-- The same as a stun: it neither moves nor turns
local function helpless(state: State, now: number, duration: number): State
	local untilTime = StunRules.earned(state.stunUntil, now, duration)
	local stunned = table.clone(recover(state, now, untilTime - now))
	stunned.stunUntil, stunned.flinchUntil, stunned.guardFrom = untilTime, untilTime, untilTime
	stunned.brokenUntil = untilTime
	return make(stunned)
end

-- Its blow was parried: it recovers for duration, and its stagger meter fills. Returns whether that stunned it.
function EnemyState.parried(
	state: State,
	now: number,
	duration: number,
	settings: Settings?,
	immunity: number?
): (State, boolean)
	if state.mode == "defeated" or state.mode == "return" or EnemyState.isBeingFinished(state, now) then
		return state, false
	end
	local after = recover(state, now, duration)
	local meter, rules = state.stagger, settings and settings.stagger
	if not meter or not rules then
		return after, false
	end
	local immune = StunRules.isImmune(state.stunUntil, now, immunity or 0)
	local filled, full = StaggerMeter.fill(meter, rules.parriedFill, now, immune, rules)
	local metered = table.clone(after)
	metered.stagger = filled
	if full then
		return helpless(make(metered), now, rules.stunTime), true
	end
	return make(metered), false
end

-- A finisher starts on it: it loses whatever it does and stands held for duration, hurt by nothing else, until
-- EnemyState.defeat ends it
function EnemyState.finish(state: State, now: number, duration: number): State
	if state.mode == "defeated" then
		return state
	end
	local held = table.clone(recover(state, now, duration))
	local untilTime = now + duration
	held.stunUntil, held.flinchUntil, held.guardFrom = untilTime, untilTime, untilTime
	held.brokenUntil, held.finishing = nil, true
	return make(held)
end

-- A heavy blow has reached it: it stands stunned for duration. Not during a swing the blow did not stop, whose wind-up
-- must stay readable, nor during a stun or within immunity of one.
function EnemyState.stun(state: State, now: number, duration: number, immunity: number, settings: Settings): State
	if state.mode == "defeated" or (state.mode == "return" and not state.wary) or state.swing then
		return state
	end
	local untilTime = StunRules.heavy(state.stunUntil, now, duration, immunity)
	if not untilTime then
		return state
	end
	local stunned = table.clone(state)
	stunned.mode = "flinch"
	if settings.dodge and state.dodge then
		stunned.dodge = EnemyDodge.cancel(state.dodge, now, settings.dodge)
	end
	stunned.stunUntil = untilTime
	-- A recovery under way that ends later still holds
	stunned.flinchUntil = math.max(untilTime, state.flinchUntil or 0)
	stunned.guardFrom = stunned.flinchUntil
	stunned.flinchImmuneUntil = math.max(stunned.flinchUntil :: number, state.flinchImmuneUntil or 0)
	stunned.returningSince, stunned.wary = nil, nil
	if settings.guard and state.guard then
		stunned.guard = EnemyGuard.lower(state.guard, now, settings.guard)
	end
	return make(stunned)
end

-- It decides to roll away from a swing. Only as it chases, so not while it swings, reels or is stunned, and neither in
-- the player's turn nor with its guard broken. A raised guard comes down for it. nil if it does not.
local function dodged(
	state: State,
	dx: number,
	dz: number,
	facingX: number,
	facingZ: number,
	now: number,
	settings: Settings,
	roll: number,
	random: EnemySwing.Random
): State?
	local rules, dodge = settings.dodge, state.dodge
	if
		not rules
		or not dodge
		or state.mode ~= "chase"
		or (state.guardFrom and now < state.guardFrom)
		or (state.guard and EnemyGuard.isBroken(state.guard, now))
		or math.sqrt(dx * dx + dz * dz) > rules.range
		or not EnemyGuard.covers(facingX, facingZ, dx, dz, rules :: any)
	then
		return nil
	end
	local rolling = EnemyDodge.react(dodge, now, rules, roll, random)
	if rolling == dodge then
		return nil
	end
	local after = table.clone(state)
	after.dodge = rolling
	if settings.guard and after.guard then
		after.guard = EnemyGuard.lower(after.guard, now, settings.guard)
	end
	if after.footwork then
		after.footwork = Footwork.commit(after.footwork) -- it comes back in, so that the fight goes on
	end
	return make(after)
end

-- Its target, id, swings at it from dx, dz away: it rolls away or raises its guard, decided by one draw, and guards if
-- it cannot roll. Not while it swings, not
-- during the player's turn after its own attack, and not once it has been hit and owes a counter.
function EnemyState.threatened(
	state: State,
	id: TargetId,
	dx: number,
	dz: number,
	facingX: number,
	facingZ: number,
	now: number,
	settings: Settings,
	random: EnemySwing.Random
): State
	if state.target ~= id or state.punished then
		return state
	end
	if state.dodge and settings.dodge and EnemyDodge.isBusy(state.dodge, now, settings.dodge) then
		return state
	end
	local roll = random()
	local away = dodged(state, dx, dz, facingX, facingZ, now, settings, roll, random)
	if away then
		return away
	end
	local rules, guard = settings.guard, state.guard
	if not rules or not guard then
		return state
	end
	local freeAt = now
	if state.mode == "flinch" then
		freeAt = state.flinchUntil or now
		if freeAt > now + rules.reaction then
			return state
		end
	elseif state.mode ~= "chase" then
		return state
	end
	if
		(state.guardFrom and now < state.guardFrom)
		or math.sqrt(dx * dx + dz * dz) > rules.range
		or not EnemyGuard.covers(facingX, facingZ, dx, dz, rules)
	then
		return state
	end
	-- The part of the draw the dodge did not take. A swing it wanted to roll from but cannot, it blocks.
	local chance = if settings.dodge then settings.dodge.chance else 0
	local guardRoll = if roll < chance then rules.parryChance else roll - chance
	local function draw(): number
		return guardRoll
	end
	local raised = if guard.stance
			and EnemyGuard.isBusy(guard, now)
			and settings.footwork
		then EnemyGuard.readyParry(guard, now, settings.footwork.stareParryChance, rules, random)
		else EnemyGuard.react(guard, now, freeAt, rules, draw)
	if guardRoll < rules.parryChance + rules.blockChance then
		raised = EnemyGuard.keepUp(raised, now, rules)
	end
	if raised == guard then
		return state
	end
	local after = table.clone(state)
	after.guard = raised
	return make(after)
end

-- A blow of amount got through. It hurts, and fills the stagger meter: full, it is stunned, also out of a swing.
-- charged is the recovery a full charged slash leaves, nil for any other blow, and share the part of the whole charge
-- this hit is, nil for all of it. Returns whether the meter stunned it.
local function takeHit(
	state: State,
	amount: number,
	now: number,
	settings: Settings,
	immunity: number,
	charged: number?,
	share: number?
): (State, boolean)
	local hurt = EnemyState.damage(state, amount, now, settings)
	if hurt == state or hurt.mode == "defeated" then
		return hurt, false
	end
	local after = table.clone(hurt)
	local meter, rules = state.stagger, settings.stagger
	local full = false
	if meter and rules then
		local fill = if charged and rules.chargedFill then rules.chargedFill * (share or 1) else amount * rules.hitCost
		local immune = StunRules.isImmune(state.stunUntil, now, immunity)
		after.stagger, full = StaggerMeter.fill(meter, fill, now, immune, rules)
	end
	-- A swing the blow did not stop goes on, its wind-up readable, unless the meter is full
	local recovers = charged ~= nil and after.swing == nil
	if (full or recovers) and settings.guard and after.guard then
		after.guard = EnemyGuard.lower(after.guard, now, settings.guard)
	end
	if full and rules then
		return helpless(make(after), now, rules.stunTime), true
	end
	return if recovers then recover(make(after), now, charged :: number) else make(after), false
end

-- A blow of amount reaches it; early in a roll it does nothing. covered is whether it comes from in front, immunity how long after a stun the meter
-- cannot stun again, charged the recovery a full charged slash leaves and share as in takeHit. Returns what its guard did, nil if the blow went through, and whether the meter filled and stunned
-- it. After a block or a parry it answers as soon as its guard is down; a broken guard leaves it open.
function EnemyState.struck(
	state: State,
	amount: number,
	covered: boolean,
	now: number,
	settings: Settings,
	immunity: number,
	charged: number?,
	share: number?
): (State, EnemyGuard.Outcome?, boolean)
	local dodge = settings.dodge
	if state.mode == "chase" and dodge and state.dodge and EnemyDodge.protects(state.dodge, now, dodge) then
		return state, nil, false -- rolled clear of it
	end
	local rules, guard = settings.guard, state.guard
	local met: EnemyGuard.State? = nil
	local outcome: EnemyGuard.Outcome? = nil
	if rules and guard and covered and state.mode == "chase" and amount > 0 then
		met, outcome = EnemyGuard.meet(guard, now, rules)
	end
	if not rules or not met or not outcome then
		local hurt, staggered = takeHit(state, amount, now, settings, immunity, charged, share)
		return hurt, nil, staggered
	end
	local after = table.clone(state)
	after.guard = met
	local meter, stagger = state.stagger, settings.stagger
	if meter and stagger then
		if outcome == "parry" then
			after.stagger = StaggerMeter.parried(meter, now, stagger)
		else
			local immune = StunRules.isImmune(state.stunUntil, now, immunity)
			local filled, full = StaggerMeter.blocked(meter, amount, now, immune, stagger)
			after.stagger = filled
			if full then
				after.guard = EnemyGuard.broken(met, now, rules)
				return helpless(make(after), now, stagger.stunTime), "break", true
			end
		end
	end
	after.nextSwingAt = math.min(state.nextSwingAt or now, now)
	if outcome == "block" and met.stance and settings.footwork then
		-- Its stance comes down soon after, once the next hit of a combo has met it too
		after.guard = EnemyGuard.release(met, now, now + settings.footwork.stareAnswer, rules)
	end
	if after.footwork then
		after.footwork = Footwork.commit(after.footwork)
	end
	if outcome == "parry" and settings.swing.counter then
		after.punished = true -- the quick swing, while the attacker reels
	end
	return make(after), outcome, false
end

-- There is nowhere to roll to
function EnemyState.cannotDodge(state: State, now: number, settings: Settings): State
	return stopDodge(state, now, settings)
end

-- Something is in the way of its circling
function EnemyState.blockedWay(state: State, now: number, settings: Settings, random: EnemySwing.Random): State
	if not state.footwork or not settings.footwork then
		return state
	end
	local after = table.clone(state)
	after.footwork = Footwork.flip(state.footwork, now, settings.footwork, random)
	return make(after)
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
