--!strict
-- What answers each kind of enemy attack, and which attacks a type uses. Plain values only, used by both sides.

local AttackKinds = {}

-- nil is a normal attack, answered by a dodge, a block or a parry. "unblockable" goes through any guard, so it must be
-- dodged. "undodgeable" catches a roll, so it must be blocked or parried.
export type Kind = "unblockable" | "undodgeable"
export type Outcome = "parry" | "block"
export type Verdict = "dodged" | "parry" | "block" | "wait" | "hit"

function AttackKinds.canDodge(kind: string?): boolean
	return kind ~= "undodgeable"
end

function AttackKinds.canGuard(kind: string?): boolean
	return kind ~= "unblockable"
end

-- What becomes of a hit that is due. invulnerable is whether a roll covered the moment the blade arrived, guard what
-- the guard did to it, and mayStillParry whether a late parry press could still be on its way.
function AttackKinds.judge(kind: string?, invulnerable: boolean, guard: Outcome?, mayStillParry: boolean): Verdict
	if invulnerable and AttackKinds.canDodge(kind) then
		return "dodged"
	elseif not AttackKinds.canGuard(kind) then
		return "hit"
	elseif guard then
		return guard
	end
	return if mayStillParry then "wait" else "hit"
end

-- A switch left out is on
export type Switches = {
	variedAttacks: boolean,
	comboAttacks: boolean,
	counterAttacks: boolean,
	footwork: boolean?,
	enemyGuard: boolean?,
	guardBreaks: boolean?,
	enemyDodge: boolean?,
}

-- The combos of one attack without those that use a special one
local function ordinaryOnly(combos: any, attacks: any): any
	local kept = {}
	for _, combo in combos do
		if not attacks[combo[1]].kind then
			table.insert(kept, combo)
		end
	end
	return if #kept > 0 then table.freeze(kept) else nil
end

-- The definition to run, as the switches in Config/Enemy say: variedCombos take the place of combos, combos of more
-- than one attack are left out, and the counter, footwork, guard, dodge and guard breaking are taken away. The same table
-- when nothing changes.
function AttackKinds.definitionFor<T>(definition: T, switches: Switches): T
	local fields = definition :: any
	local combos = if switches.variedAttacks and fields.variedCombos then fields.variedCombos else fields.combos
	if not switches.comboAttacks then
		local singles = {}
		for _, combo in combos do
			if #combo == 1 then
				table.insert(singles, combo)
			end
		end
		if #singles < #combos then
			combos = table.freeze(singles)
		end
	end

	local copy = table.clone(fields)
	copy.combos = combos
	if not switches.counterAttacks and fields.swing and fields.swing.counter then
		copy.swing = table.clone(fields.swing)
		copy.swing.counter = nil
		table.freeze(copy.swing)
	end
	if switches.footwork == false then
		copy.footwork = nil
	end
	if switches.enemyGuard == false then
		copy.guard = nil
	end
	if switches.enemyDodge == false then
		copy.dodge = nil
	end
	if not switches.variedAttacks and fields.guardPunish then
		copy.guardPunish = ordinaryOnly(fields.guardPunish, fields.attacks)
	end
	if switches.guardBreaks == false and fields.attacks then
		local attacks = {}
		for index, attack in fields.attacks do
			if attack.breaksGuard then
				attack = table.clone(attack)
				attack.breaksGuard = nil
				table.freeze(attack)
			end
			attacks[index] = attack
		end
		copy.attacks = table.freeze(attacks)
	end

	local same = true
	for _, key in { "combos", "swing", "footwork", "guard", "dodge", "guardPunish", "attacks" } do
		if copy[key] ~= fields[key] then
			same = false
		end
	end
	return if same then definition else (table.freeze(copy) :: any) :: T
end

return AttackKinds
