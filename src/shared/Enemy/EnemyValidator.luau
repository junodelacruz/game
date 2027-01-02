--!strict
-- Checks enemy definitions and describes every problem found.
-- Takes unknown values because its job is to catch data that does not match the types.

local EnemyValidator = {}

type Check = (value: unknown) -> boolean
type Rule = { check: Check, expected: string, optional: boolean? }
-- Each field has a rule, or a shape of its own when it is a table, or { list = shape } for a list of them
type Shape = { [string]: any }

local function isNumber(value: unknown): boolean
	-- Not NaN, which differs from itself, and not infinite
	return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local TEXT: Rule = {
	check = function(value)
		return type(value) == "string" and string.match(value, "%S") ~= nil
	end,
	expected = "text",
}
local POSITIVE: Rule = {
	check = function(value)
		return isNumber(value) and (value :: number) > 0
	end,
	expected = "a number above 0",
}
local NOT_NEGATIVE: Rule = {
	check = function(value)
		return isNumber(value) and (value :: number) >= 0
	end,
	expected = "a number, 0 or more",
}
local HALF_ANGLE: Rule = {
	check = function(value)
		return isNumber(value) and (value :: number) > 0 and (value :: number) <= 180
	end,
	expected = "a number above 0, up to 180",
}
local ASSET: Rule = {
	check = function(value)
		return type(value) == "string" and string.match(value, "^rbxassetid://%d+$") ~= nil
	end,
	expected = 'an asset id like "rbxassetid://123"',
}

local BOOLEAN: Rule = {
	check = function(value)
		return type(value) == "boolean"
	end,
	expected = "true or false",
}
local OPTIONAL_NOT_NEGATIVE: Rule = { check = NOT_NEGATIVE.check, expected = NOT_NEGATIVE.expected, optional = true }

local OPTIONAL_TEXT: Rule = { check = TEXT.check, expected = TEXT.expected, optional = true }

local KIND: Rule = {
	check = function(value)
		return value == "unblockable" or value == "undodgeable"
	end,
	expected = '"unblockable" or "undodgeable"',
	optional = true,
}
local OPTIONAL_POSITIVE: Rule = { check = POSITIVE.check, expected = POSITIVE.expected, optional = true }

-- An optional table of these numbers, each 0 or more, and of these pairs, such as { min, max }, the first not larger
local function numbers(names: { string }, pairs_: { [string]: { string } }): Rule
	local expected = table.clone(names)
	for name in pairs_ do
		table.insert(expected, name)
	end
	table.sort(expected)
	return {
		check = function(value)
			if type(value) ~= "table" then
				return false
			end
			local fields = value :: { [string]: any }
			for _, name in names do
				if not NOT_NEGATIVE.check(fields[name]) then
					return false
				end
			end
			for name, ends in pairs_ do
				local range = fields[name]
				if type(range) ~= "table" then
					return false
				end
				local low, high = range[ends[1]], range[ends[2]]
				if not NOT_NEGATIVE.check(low) or not NOT_NEGATIVE.check(high) or low > high then
					return false
				end
			end
			for key in fields do
				if not table.find(expected, key) then
					return false
				end
			end
			return true
		end,
		expected = `numbers, 0 or more: {table.concat(expected, ", ")}`,
		optional = true,
	}
end

local FOOTWORK = numbers({
	"engageRange",
	"radius",
	"band",
	"retreatRadius",
	"retreatTime",
	"waitRadius",
	"speed",
	"acceleration",
	"heldGuard",
	"stareChance",
	"stareBreakRange",
	"stareAnswer",
	"stareParryChance",
}, {
	stareAfter = { "min", "max" },
	stareTime = { "min", "max" },
	switch = { "min", "max" },
	patience = { "min", "max" },
	whiff = { "from", "to" },
	afterRoll = { "from", "to" },
})

local GUARD = numbers({
	"parryChance",
	"blockChance",
	"reaction",
	"holdTime",
	"cooldown",
	"parryWindow",
	"halfAngle",
	"range",
	"restAfterSwing",
	"breakCooldown",
}, {})

local DODGE = numbers({
	"chance",
	"range",
	"halfAngle",
	"reaction",
	"duration",
	"protect",
	"cooldown",
	"distance",
	"backChance",
	"startSpeed",
}, {})

local STAGGER = numbers({
	"max",
	"hitCost",
	"blockCost",
	"parryRelief",
	"parriedFill",
	"chargedFill",
	"drain",
	"drainDelay",
	"stunTime",
}, {})

local OPTIONAL_BOOLEAN: Rule = { check = BOOLEAN.check, expected = BOOLEAN.expected, optional = true }

local ATTACK: Shape = {
	breaksGuard = OPTIONAL_BOOLEAN,
	kind = KIND,
	slash = OPTIONAL_TEXT,
	holdMax = OPTIONAL_NOT_NEGATIVE,
	lockTime = OPTIONAL_POSITIVE,
	catchRange = OPTIONAL_POSITIVE,
	catchTime = OPTIONAL_POSITIVE,
	catchFollow = OPTIONAL_NOT_NEGATIVE,
	clip = ASSET,
	legs = { check = ASSET.check, expected = ASSET.expected, optional = true } :: Rule,
	effect = POSITIVE,
	hitTime = POSITIVE,
	windUp = POSITIVE,
	recovery = NOT_NEGATIVE,
	damage = POSITIVE,
	hit = { range = POSITIVE, halfAngle = HALF_ANGLE, maxHeight = POSITIVE },
	lunge = NOT_NEGATIVE,
	flinchable = BOOLEAN,
}

local COMBOS: Rule = {
	check = function(value)
		if type(value) ~= "table" or #value == 0 then
			return false
		end
		for _, combo in value :: { unknown } do
			if type(combo) ~= "table" or #combo == 0 then
				return false
			end
			for _, attack in combo :: { unknown } do
				if not isNumber(attack) or (attack :: number) < 1 or (attack :: number) % 1 ~= 0 then
					return false
				end
			end
		end
		return true
	end,
	expected = "a list of lists of attack numbers",
}

local OPTIONAL_COMBOS: Rule = { check = COMBOS.check, expected = COMBOS.expected, optional = true }

local COUNTER: Rule = {
	check = function(value)
		if type(value) ~= "table" then
			return false
		end
		local counter = value :: { [string]: unknown }
		local attack = counter.attack
		return isNumber(attack)
			and (attack :: number) >= 1
			and (attack :: number) % 1 == 0
			and POSITIVE.check(counter.windUp)
			and POSITIVE.check(counter.window)
	end,
	expected = "{ attack, windUp, window }",
	optional = true,
}

local DEFINITION: Shape = {
	footwork = FOOTWORK,
	guard = GUARD,
	dodge = DODGE,
	stagger = STAGGER,
	guardPunish = OPTIONAL_COMBOS,
	variedCombos = OPTIONAL_COMBOS,
	id = TEXT,
	maxHealth = POSITIVE,
	speed = POSITIVE,
	leashDistance = POSITIVE,
	respawnDelay = POSITIVE,
	sight = { range = POSITIVE, halfAngle = HALF_ANGLE, closeRange = NOT_NEGATIVE },
	swing = {
		startDistance = POSITIVE,
		holdMax = NOT_NEGATIVE,
		pause = { min = NOT_NEGATIVE, max = NOT_NEGATIVE },
		lockTime = POSITIVE,
		lungeTime = POSITIVE,
		strikeTime = POSITIVE,
		stopDistance = NOT_NEGATIVE,
		lead = OPTIONAL_NOT_NEGATIVE,
		lungeSettle = OPTIONAL_NOT_NEGATIVE,
		counter = COUNTER,
		followUp = { link = NOT_NEGATIVE, windUp = POSITIVE, holdMax = NOT_NEGATIVE, lunge = NOT_NEGATIVE },
	},
	attacks = { list = ATTACK },
	combos = COMBOS,
	flinch = { duration = POSITIVE, immunity = NOT_NEGATIVE },
	animations = { idle = ASSET, run = ASSET },
}

-- The first of each pair must not be larger than the second
local LIMITS = {
	{ "sight.closeRange", "sight.range" },
	{ "sight.range", "leashDistance" }, -- or it would notice players it gives up on at once
	{ "swing.pause.min", "swing.pause.max" },
	{ "swing.strikeTime", "swing.lockTime" }, -- or it would still turn while the blade moves
	{ "swing.lockTime", "swing.lungeTime" },
	{ "swing.lungeTime", "swing.followUp.windUp" },
	{ "swing.lungeSettle", "swing.lungeTime" },
	{ "swing.lungeTime", "swing.counter.windUp" },
}

-- The same, between a shared value and each attack's
local ATTACK_LIMITS = {
	{ "swing.startDistance", "hit.range" }, -- or it would swing at players it cannot reach
	{ "swing.lungeTime", "windUp" },
	{ "swing.strikeTime", "hitTime" },
}

local function sortedKeys(value: { [any]: any }): { any }
	local keys = {}
	for key in value do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return keys
end

local function isRule(rule: any): boolean
	return type(rule.check) == "function"
end

local checkList: (value: { [any]: any }, shape: Shape, name: string, where: string, errors: { string }) -> ()

-- path is where value is in the definition, such as "attack.", and "" at the top
local function checkShape(value: { [any]: any }, shape: Shape, path: string, where: string, errors: { string })
	for _, key in sortedKeys(value) do
		-- A misspelled field would otherwise only show up as another one missing
		if shape[key] == nil then
			table.insert(errors, `{where}: unknown field "{path}{tostring(key)}"`)
		end
	end
	for _, key in sortedKeys(shape) do
		local field, rule = value[key], shape[key]
		if field == nil then
			if not rule.optional then
				table.insert(errors, `{where}: missing "{path}{key}"`)
			end
		elseif isRule(rule) then
			if not rule.check(field) then
				table.insert(errors, `{where}: "{path}{key}" must be {rule.expected}`)
			end
		elseif type(field) ~= "table" then
			table.insert(errors, `{where}: "{path}{key}" must be a table`)
		elseif rule.list then
			checkList(field, rule.list, `{path}{key}`, where, errors)
		else
			checkShape(field, rule, `{path}{key}.`, where, errors)
		end
	end
end

function checkList(value: { [any]: any }, shape: Shape, name: string, where: string, errors: { string })
	if #value == 0 then
		table.insert(errors, `{where}: "{name}" must not be empty`)
	end
	for index, item in value do
		if type(item) ~= "table" then
			table.insert(errors, `{where}: "{name}[{index}]" must be a table`)
		else
			checkShape(item, shape, `{name}[{index}].`, where, errors)
		end
	end
end

-- The number at a path such as "swing.lockTime", or nil if there is none
local function numberAt(definition: { [any]: any }, path: string): number?
	local value: any = definition
	for key in string.gmatch(path, "[^.]+") do
		if type(value) ~= "table" then
			return nil
		end
		value = value[key]
	end
	return if isNumber(value) then value else nil
end

local function checkLimits(definition: { [any]: any }, where: string, errors: { string })
	for _, limit in LIMITS do
		local low, high = numberAt(definition, limit[1]), numberAt(definition, limit[2])
		if low and high and low > high then
			table.insert(errors, `{where}: "{limit[1]}" must not be more than "{limit[2]}"`)
		end
	end
	if type(definition.attacks) ~= "table" then
		return
	end
	for _, field in { "combos", "variedCombos", "guardPunish" } do
		local combos = definition[field]
		if COMBOS.check(combos) and #definition.attacks > 0 then
			for index, combo in combos do
				for step, attack in combo do
					local data = definition.attacks[attack]
					if attack > #definition.attacks then
						table.insert(errors, `{where}: "{field}[{index}]" names an attack it does not have`)
						break
					elseif step > 1 and type(data) == "table" and data.kind ~= nil and KIND.check(data.kind) then
						table.insert(errors, `{where}: "{field}[{index}]" follows up with a special attack`)
						break
					end
				end
			end
		end
	end
	local counter = if type(definition.swing) == "table" then definition.swing.counter else nil
	if counter and COUNTER.check(counter) then
		local data = definition.attacks[counter.attack]
		if not data then
			table.insert(errors, `{where}: "swing.counter.attack" names an attack it does not have`)
		elseif type(data) == "table" and data.kind ~= nil then
			table.insert(errors, `{where}: "swing.counter.attack" is a special attack`)
		end
	end
	-- Clients find a swing's effect and slash by its clip, so one clip cannot have two of either
	local effects: { [string]: unknown } = {}
	local slashes: { [string]: unknown } = {}
	for index, attack in definition.attacks do
		if type(attack) == "table" and type(attack.clip) == "string" then
			local effect = effects[attack.clip]
			if effect ~= nil and effect ~= attack.effect then
				table.insert(errors, `{where}: "attacks[{index}]" shares a clip but not its effect`)
			end
			effects[attack.clip] = attack.effect
			local slash = attack.slash or false
			if slashes[attack.clip] ~= nil and slashes[attack.clip] ~= slash then
				table.insert(errors, `{where}: "attacks[{index}]" shares a clip but not its slash`)
			end
			slashes[attack.clip] = slash
		end
	end
	for index, attack in definition.attacks do
		for _, limit in ATTACK_LIMITS do
			local low = numberAt(definition, limit[1])
			local high = if type(attack) == "table" then numberAt(attack, limit[2]) else nil
			if low and high and low > high then
				table.insert(errors, `{where}: "{limit[1]}" must not be more than "attacks[{index}].{limit[2]}"`)
			end
		end
	end
end

-- Returns one message per problem. An empty list means everything is valid.
function EnemyValidator.validate(definitions: { unknown }): { string }
	local errors: { string } = {}
	local seen: { [string]: boolean } = {}

	for index, definition in definitions do
		if type(definition) ~= "table" then
			table.insert(errors, `Enemy #{index}: must be a table`)
			continue
		end
		local fields = definition :: { [any]: any }
		local id: string? = if TEXT.check(fields.id) then fields.id else nil
		local where = if id then `Enemy "{id}"` else `Enemy #{index}`

		checkShape(fields, DEFINITION, "", where, errors)
		checkLimits(fields, where, errors)
		if id then
			if seen[id] then
				table.insert(errors, `{where}: duplicate id`)
			end
			seen[id] = true
		end
	end

	return errors
end

return EnemyValidator
