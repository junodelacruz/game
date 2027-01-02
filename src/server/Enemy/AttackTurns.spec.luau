--!strict
local AttackTurns = require("./AttackTurns")

local RULES = { attacks = { min = 2, max = 3 }, timeout = 8, nearRange = 16 }

local function low(): number
	return 0
end

local function fighter(id: number, changes: { [string]: any }?): AttackTurns.Fighter
	local result: any = {
		id = id,
		target = 100,
		able = true,
		near = true,
		swinging = false,
		attacks = 0,
		urgent = false,
	}
	for key, value in changes or {} do
		result[key] = value
	end
	return result
end

local function update(state: AttackTurns.State, now: number, fighters: { AttackTurns.Fighter }): AttackTurns.State
	return AttackTurns.update(state, now, fighters, RULES, low)
end

-- Enemy 1 holds the turn of two attacks from time 0
local function started(): AttackTurns.State
	return update(AttackTurns.new(), 0, { fighter(1), fighter(2) })
end

local function holder(state: AttackTurns.State): number?
	local turn = state[100]
	return if turn then turn.holder else nil
end

return {
	["gives the turn to one enemy only"] = function()
		local state = started()
		assert(AttackTurns.mayAttack(state, 100, 1) == true, "unexpected")
		assert(AttackTurns.mayAttack(state, 100, 2) == false, "unexpected")
	end,

	["changes nothing while nothing happens"] = function()
		local state = started()
		assert(update(state, 1, { fighter(1), fighter(2) }) == state, "unexpected")
	end,

	["passes on once its attacks are over, and back again"] = function()
		local state = update(started(), 1, { fighter(1, { attacks = 1 }), fighter(2) })
		assert(holder(state) == 1, "unexpected")
		state = update(state, 2, { fighter(1, { attacks = 2, swinging = true }), fighter(2) })
		assert(holder(state) == 1, "unexpected") -- its last swing is still going
		state = update(state, 3, { fighter(1, { attacks = 2 }), fighter(2) })
		assert(holder(state) == 2, "unexpected")
		state = update(state, 4, { fighter(1, { attacks = 2 }), fighter(2, { attacks = 2 }) })
		assert(holder(state) == 1, "unexpected")
	end,

	["draws the number of attacks from the range"] = function()
		local state = AttackTurns.update(AttackTurns.new(), 0, { fighter(1) }, RULES, function()
			return 0.999
		end)
		assert(state[100].left == 3, "unexpected")
	end,

	["lets a lone enemy start a new turn at once"] = function()
		local state = update(AttackTurns.new(), 0, { fighter(1) })
		state = update(state, 1, { fighter(1, { attacks = 2 }) })
		assert(holder(state) == 1, "unexpected")
		assert(state[100].left == 2, "unexpected")
	end,

	["passes on when the holder is staggered, dies or loses the player"] = function()
		assert(holder(update(started(), 1, { fighter(1, { able = false }), fighter(2) })) == 2, "unexpected")
		assert(holder(update(started(), 1, { fighter(2) })) == 2, "unexpected")
		assert(holder(update(started(), 1, { fighter(1, { target = 200 }), fighter(2) })) == 2, "unexpected")
	end,

	["keeps everybody waiting while another swing is on its way"] = function()
		local state = update(started(), 1, { fighter(1, { able = false }), fighter(2, { swinging = true }) })
		assert(holder(state) == nil, "unexpected")
		assert(holder(update(state, 2, { fighter(1, { able = false }), fighter(2) })) == 2, "unexpected")
	end,

	["has its own order for each player"] = function()
		local state = update(AttackTurns.new(), 0, { fighter(1), fighter(2, { target = 200 }) })
		assert(AttackTurns.mayAttack(state, 100, 1) == true, "unexpected")
		assert(AttackTurns.mayAttack(state, 200, 2) == true, "unexpected")
		assert(AttackTurns.mayAttack(state, 200, 1) == false, "unexpected")
	end,

	["lets an enemy that owes an answer in for one attack"] = function()
		local state = update(started(), 1, { fighter(1), fighter(2, { urgent = true }) })
		assert(holder(state) == 2, "unexpected")
		assert(state[100].left == 1, "unexpected")
		state = update(state, 2, { fighter(1), fighter(2, { attacks = 1 }) })
		assert(holder(state) == 1, "unexpected")
	end,

	["does not interrupt a swing for an answer"] = function()
		local state =
			update(started(), 1, { fighter(1, { attacks = 1, swinging = true }), fighter(2, { urgent = true }) })
		assert(holder(state) == 1, "unexpected")
	end,

	["gives way from a far enemy to a near one"] = function()
		assert(holder(update(started(), 1, { fighter(1, { near = false }), fighter(2) })) == 2, "unexpected")
		local state = update(AttackTurns.new(), 0, { fighter(1, { near = false }), fighter(2) })
		assert(holder(state) == 2, "unexpected")
	end,

	["passes on a turn that brings no attack"] = function()
		assert(holder(update(started(), 7.9, { fighter(1), fighter(2) })) == 1, "unexpected")
		assert(holder(update(started(), 8, { fighter(1), fighter(2) })) == 2, "unexpected")
	end,

	["forgets a player nobody fights"] = function()
		assert(update(started(), 1, {})[100] == nil, "unexpected")
	end,
}
