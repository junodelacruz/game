--!strict
-- Checks enemy definitions and describes every problem found.
-- Takes unknown values because its job is to catch data that does not match the types.

local EnemyValidator = {}

type Check = (value: unknown) -> boolean
type Rule = { check: Check, expected: string }
-- Each field has a rule, or a shape of its own when it is a table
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

local DEFINITION: Shape = {
	id = TEXT,
	maxHealth = POSITIVE,
	speed = POSITIVE,
	leashDistance = POSITIVE,
	respawnDelay = POSITIVE,
	sight = { range = POSITIVE, halfAngle = HALF_ANGLE, closeRange = NOT_NEGATIVE },
	attack = {
		startDistance = POSITIVE,
		hit = { range = POSITIVE, halfAngle = HALF_ANGLE, maxHeight = POSITIVE },
		windUp = POSITIVE,
		duration = POSITIVE,
		pause = NOT_NEGATIVE,
		damage = POSITIVE,
	},
	animations = { idle = ASSET, run = ASSET, attack = { clip = ASSET, hitTime = POSITIVE } },
}

-- The first of each pair must not be larger than the second
local LIMITS = {
	{ "sight.closeRange", "sight.range" },
	{ "sight.range", "leashDistance" }, -- or it would notice players it gives up on at once
	{ "attack.startDistance", "attack.hit.range" }, -- or it would swing at players it cannot reach
	{ "attack.windUp", "attack.duration" },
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
			table.insert(errors, `{where}: missing "{path}{key}"`)
		elseif isRule(rule) then
			if not rule.check(field) then
				table.insert(errors, `{where}: "{path}{key}" must be {rule.expected}`)
			end
		elseif type(field) ~= "table" then
			table.insert(errors, `{where}: "{path}{key}" must be a table`)
		else
			checkShape(field, rule, `{path}{key}.`, where, errors)
		end
	end
end

-- The number at a path such as "attack.windUp", or nil if there is none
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
