--!strict
-- Checks NPC definitions and describes every problem found.
-- Takes unknown values because its job is to catch data that does not match the types.

local NpcValidator = {}

local NPC_FIELDS = { id = true, displayName = true, confirmText = true, start = true, conversations = true }
local CONVERSATION_FIELDS = { lines = true }
local LINE_FIELDS = { text = true }

local function isText(value: unknown): boolean
	return type(value) == "string" and string.match(value, "%S") ~= nil
end

-- A misspelled optional field would otherwise be ignored without any sign
local function checkFields(value: { [any]: any }, allowed: { [string]: boolean }, where: string, errors: { string })
	local unknownFields: { string } = {}
	for key in value do
		if not allowed[key] then
			table.insert(unknownFields, tostring(key))
		end
	end
	table.sort(unknownFields)

	for _, field in unknownFields do
		table.insert(errors, `{where}: unknown field "{field}"`)
	end
end

-- True for a list numbered 1..n with at least one entry and no gaps
local function isFilledList(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	local list = value :: { [any]: any }

	local count = 0
	for _ in list do
		count += 1
	end
	for index = 1, count do
		if list[index] == nil then
			return false
		end
	end

	return count > 0
end

local function checkConversation(conversation: unknown, where: string, errors: { string })
	if type(conversation) ~= "table" then
		table.insert(errors, `{where}: must be a table`)
		return
	end
	local fields = conversation :: { [any]: any }
	checkFields(fields, CONVERSATION_FIELDS, where, errors)

	if not isFilledList(fields.lines) then
		table.insert(errors, `{where}: "lines" must be a non-empty list`)
		return
	end

	for index, line in fields.lines :: { unknown } do
		local lineWhere = `{where}, line {index}`
		if type(line) ~= "table" then
			table.insert(errors, `{lineWhere}: must be a table`)
			continue
		end
		local lineFields = line :: { [any]: any }
		checkFields(lineFields, LINE_FIELDS, lineWhere, errors)

		if not isText(lineFields.text) then
			table.insert(errors, `{lineWhere}: missing "text"`)
		end
	end
end

local function checkDefinition(definition: unknown, where: string, errors: { string })
	if type(definition) ~= "table" then
		table.insert(errors, `{where}: must be a table`)
		return
	end
	local npc = definition :: { [any]: any }
	checkFields(npc, NPC_FIELDS, where, errors)

	for _, field in { "id", "displayName", "start" } do
		if not isText(npc[field]) then
			table.insert(errors, `{where}: missing "{field}"`)
		end
	end
	if npc.confirmText ~= nil and not isText(npc.confirmText) then
		table.insert(errors, `{where}: "confirmText" must be text, or left out`)
	end

	if type(npc.conversations) ~= "table" then
		table.insert(errors, `{where}: missing "conversations"`)
		return
	end
	local conversations = npc.conversations :: { [any]: any }

	local keys: { string } = {}
	for key in conversations do
		if type(key) == "string" then
			table.insert(keys, key)
		else
			table.insert(errors, `{where}: conversation keys must be names, got {tostring(key)}`)
		end
	end
	table.sort(keys)

	if next(conversations) == nil then
		table.insert(errors, `{where}: "conversations" is empty`)
	end
	for _, key in keys do
		checkConversation(conversations[key], `{where}, conversation "{key}"`, errors)
	end

	if isText(npc.start) and conversations[npc.start] == nil then
		table.insert(errors, `{where}: "start" names "{npc.start}", which is not a conversation`)
	end
end

local function idOf(definition: unknown): string?
	if type(definition) ~= "table" then
		return nil
	end
	local id = (definition :: { [any]: any }).id
	return if isText(id) then id else nil
end

-- Returns one message per problem. An empty list means everything is valid.
function NpcValidator.validate(definitions: { unknown }): { string }
	local errors: { string } = {}
	local seen: { [string]: boolean } = {}

	for index, definition in definitions do
		local id = idOf(definition)
		local where = if id then `NPC "{id}"` else `NPC #{index}`
		checkDefinition(definition, where, errors)

		if id then
			if seen[id] then
				table.insert(errors, `{where}: duplicate id`)
			end
			seen[id] = true
		end
	end

	return errors
end

return NpcValidator
