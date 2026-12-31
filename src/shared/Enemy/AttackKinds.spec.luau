--!strict
local AttackKinds = require("./AttackKinds")

local function expect(actual: unknown, expected: unknown)
	assert(actual == expected, `expected {expected}, got {actual}`)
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
		expect(AttackKinds.definitionFor(definition, false), definition)
		local varied = AttackKinds.definitionFor(definition, true)
		expect(varied.combos, definition.variedCombos)
		expect(varied.id, "Tester")
		expect(definition.combos[2], nil)
		local plain = { combos = { { 1 } } }
		expect(AttackKinds.definitionFor(plain, true), plain)
	end,
}
