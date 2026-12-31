--!strict
local AttackKinds = require("./AttackKinds")

local function expect(actual: unknown, expected: unknown)
	assert(actual == expected, `expected {expected}, got {actual}`)
end

local function switches(varied: boolean, combo: boolean, counter: boolean): AttackKinds.Switches
	return { variedAttacks = varied, comboAttacks = combo, counterAttacks = counter }
end

return {
	["judge: a normal attack is answered by a dodge, a block or a parry"] = function()
		expect(AttackKinds.judge(nil, true, nil, true), "dodged")
		expect(AttackKinds.judge(nil, false, "block", false), "block")
		expect(AttackKinds.judge(nil, false, "parry", false), "parry")
		expect(AttackKinds.judge(nil, false, nil, true), "wait")
		expect(AttackKinds.judge(nil, false, nil, false), "hit")
	end,
	["judge: an unblockable goes through any guard, without waiting for a parry"] = function()
		expect(AttackKinds.judge("unblockable", true, nil, true), "dodged")
		expect(AttackKinds.judge("unblockable", false, "block", true), "hit")
		expect(AttackKinds.judge("unblockable", false, "parry", true), "hit")
		expect(AttackKinds.judge("unblockable", false, nil, true), "hit")
	end,
	["judge: a roll does not avoid an undodgeable"] = function()
		expect(AttackKinds.judge("undodgeable", true, nil, false), "hit")
		expect(AttackKinds.judge("undodgeable", true, nil, true), "wait")
		expect(AttackKinds.judge("undodgeable", true, "parry", false), "parry")
		expect(AttackKinds.judge("undodgeable", false, "block", false), "block")
	end,
	["definitionFor: the switch picks the combos and nothing else"] = function()
		local definition = { id = "Tester", combos = { { 1 } }, variedCombos = { { 1 }, { 2 } } }
		expect(AttackKinds.definitionFor(definition, switches(false, true, true)), definition)
		local varied = AttackKinds.definitionFor(definition, switches(true, true, true))
		expect(varied.combos, definition.variedCombos)
		expect(varied.id, "Tester")
		expect(definition.combos[2], nil)
		local plain = { combos = { { 1 } } }
		expect(AttackKinds.definitionFor(plain, switches(true, true, true)), plain)
	end,
	["definitionFor: without combo attacks only the single swings are left"] = function()
		local definition = { combos = { { 1 }, { 1, 2 }, { 2 } } }
		local singles = AttackKinds.definitionFor(definition, switches(true, false, true))
		expect(#singles.combos, 2)
		expect(singles.combos[2][1], 2)
		expect(#definition.combos, 3)
	end,
	["definitionFor: without counters the counter is taken away"] = function()
		local definition = { combos = { { 1 } }, swing = { counter = { attack = 1 } } }
		expect(AttackKinds.definitionFor(definition, switches(true, true, true)), definition)
		local without = AttackKinds.definitionFor(definition, switches(true, true, false))
		expect(without.swing.counter, nil)
		expect(definition.swing.counter.attack, 1)
	end,
	["definitionFor: footwork, guard and guard breaking have their switches (issues #164 and #165)"] = function()
		local definition = {
			combos = { { 1 } },
			attacks = { { breaksGuard = true }, { kind = "unblockable" } },
			footwork = {},
			guard = {},
			guardPunish = { { 1 }, { 2 } },
		}
		expect(AttackKinds.definitionFor(definition, switches(true, true, true)).guardPunish[2][1], 2)
		local off: any = AttackKinds.definitionFor(definition, {
			variedAttacks = false,
			comboAttacks = true,
			counterAttacks = true,
			footwork = false,
			enemyGuard = false,
			guardBreaks = false,
		})
		expect(off.footwork, nil)
		expect(off.guard, nil)
		expect(#off.guardPunish, 1)
		expect(off.attacks[1].breaksGuard, nil)
		expect(definition.attacks[1].breaksGuard, true)
	end,
}
