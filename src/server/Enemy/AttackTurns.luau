--!strict
-- Whose turn it is to attack a player (issue #226): of the enemies fighting them, one presses the attack for a few
-- attacks, then the one that has waited longest takes over. Every player has their own order. Plain values only. A state
-- is never edited, and nothing changing returns the same table.

local AttackTurns = {}

export type Rules = {
	attacks: { min: number, max: number }, -- in one turn; a combo is one
	timeout: number, -- a turn with no attack for this long passes on
	nearRange: number, -- an enemy farther than this gives way to one within it
}

-- One enemy that fights a player
export type Fighter = {
	id: number,
	target: number, -- the player
	able: boolean, -- not stunned
	near: boolean,
	swinging: boolean,
	attacks: number, -- begun by it so far, only ever going up
	urgent: boolean, -- it owes the answer to a hit or a parry
}

export type Turn = {
	holder: number?,
	left: number, -- attacks the holder still has
	seen: number, -- the holder's attacks when last counted
	since: number, -- when it got the turn or last attacked
	queue: { number }, -- everybody fighting this player, the next in line first
}

export type State = { [number]: Turn } -- by player

export type Random = () -> number

function AttackTurns.new(): State
	return table.freeze({})
end

function AttackTurns.mayAttack(state: State, target: number, id: number): boolean
	local turn = state[target]
	return turn ~= nil and turn.holder == id
end

local function sameTurn(a: Turn, b: Turn): boolean
	if a.holder ~= b.holder or a.left ~= b.left or a.seen ~= b.seen or a.since ~= b.since then
		return false
	end
	if #a.queue ~= #b.queue then
		return false
	end
	for index, id in a.queue do
		if b.queue[index] ~= id then
			return false
		end
	end
	return true
end

local function toBack(queue: { number }, id: number)
	local index = table.find(queue, id)
	if index then
		table.remove(queue, index)
		table.insert(queue, id)
	end
end

-- The one to go next: one that owes an answer, else one that is near, else whoever has waited longest
local function nextInLine(queue: { number }, fighters: { [number]: Fighter }): Fighter?
	local near: Fighter? = nil
	local any: Fighter? = nil
	for _, id in queue do
		local fighter = fighters[id]
		if fighter.able then
			if fighter.urgent then
				return fighter
			end
			any = any or fighter
			if fighter.near then
				near = near or fighter
			end
		end
	end
	return near or any
end

local function updateTurn(turn: Turn?, now: number, list: { Fighter }, rules: Rules, random: Random): Turn
	local fighters: { [number]: Fighter } = {}
	for _, fighter in list do
		fighters[fighter.id] = fighter
	end

	local queue: { number } = {}
	for _, id in if turn then turn.queue else {} do
		if fighters[id] then
			table.insert(queue, id)
		end
	end
	for _, fighter in list do
		if not table.find(queue, fighter.id) then
			table.insert(queue, fighter.id)
		end
	end

	local holder = if turn and turn.holder then fighters[turn.holder] else nil
	local left, seen, since = 0, 0, now
	if turn and holder then
		left, seen, since = turn.left, turn.seen, turn.since
		if holder.attacks > seen then
			left -= holder.attacks - seen
			seen, since = holder.attacks, now
		end
	end

	-- It keeps the turn until its swing is over, unless it can no longer fight
	local over = false
	if holder and not holder.able then
		over = true
	elseif holder and not holder.swinging then
		over = left <= 0 or now - since >= rules.timeout
		for _, fighter in list do
			if fighter.id ~= holder.id and fighter.able then
				-- One that has to answer takes over at once, and a near one does from one that is far off
				over = over or (fighter.urgent and not holder.urgent) or (fighter.near and not holder.near)
			end
		end
	end
	if holder and over then
		toBack(queue, holder.id)
		holder = nil
	end

	if not holder then
		local swinging = false
		for _, fighter in list do
			swinging = swinging or (fighter.able and fighter.swinging)
		end
		-- Nobody new goes in while a blade is still on its way
		local chosen = if swinging then nil else nextInLine(queue, fighters)
		holder = chosen
		if chosen then
			local range = rules.attacks
			local drawn = range.min + math.floor(random() * (range.max - range.min + 1))
			-- An answer out of turn is one attack, so that hitting a waiting enemy does not earn it a whole turn
			left = if chosen.urgent then 1 else math.min(drawn, range.max)
			seen, since = chosen.attacks, now
		else
			left, seen, since = 0, 0, now
		end
	end

	return { holder = if holder then holder.id else nil, left = left, seen = seen, since = since, queue = queue }
end

-- fighters holds every enemy now fighting somebody, in a steady order
function AttackTurns.update(state: State, now: number, fighters: { Fighter }, rules: Rules, random: Random): State
	local byTarget: { [number]: { Fighter } } = {}
	for _, fighter in fighters do
		local list = byTarget[fighter.target]
		if not list then
			list = {}
			byTarget[fighter.target] = list
		end
		table.insert(list, fighter)
	end

	local after: { [number]: Turn } = {}
	local changed = false
	for target, list in byTarget do
		local before = state[target]
		local turn = updateTurn(before, now, list, rules, random)
		-- since only counts while somebody holds the turn
		if before and before.holder == nil and turn.holder == nil then
			turn.since = before.since
		end
		if before and sameTurn(before, turn) then
			after[target] = before
		else
			table.freeze(turn.queue)
			after[target] = table.freeze(turn)
			changed = true
		end
	end
	for target in state do
		changed = changed or after[target] == nil
	end
	return if changed then table.freeze(after) else state
end

return AttackTurns
