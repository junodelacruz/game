--!strict
local NpcValidator = require("./NpcValidator")

-- A fresh valid definition each time, so a test can break one thing in it
local function valid(): { [string]: any }
	return {
		id = "Tester",
		displayName = "Tester",
		start = "greeting",
		conversations = { greeting = { lines = { { text = "hello" } } } },
	}
end

local function expectErrors(definitions: { unknown }, expected: { string })
	local actual = table.concat(NpcValidator.validate(definitions), "\n")
	local wanted = table.concat(expected, "\n")
	assert(actual == wanted, `expected:\n{wanted}\ngot:\n{actual}`)
end

local function broken(field: string, value: unknown): { unknown }
	local npc = valid()
	npc[field] = value
	return { npc }
end

return {
	["valid: no errors"] = function()
		expectErrors({ valid() }, {})
	end,
	["missing: id is reported by position"] = function()
		expectErrors(broken("id", nil), { 'NPC #1: missing "id"' })
	end,
	["missing: displayName, start and conversations"] = function()
		expectErrors(broken("displayName", nil), { 'NPC "Tester": missing "displayName"' })
		expectErrors(broken("start", nil), { 'NPC "Tester": missing "start"' })
		expectErrors(broken("conversations", nil), { 'NPC "Tester": missing "conversations"' })
	end,
	["confirmText: must be text when given"] = function()
		expectErrors(broken("confirmText", ""), { 'NPC "Tester": "confirmText" must be text, or left out' })
	end,
	["unknown field: typos are reported"] = function()
		expectErrors(broken("confirmTxt", "Hi?"), { 'NPC "Tester": unknown field "confirmTxt"' })
	end,
	["id: duplicates are reported"] = function()
		expectErrors({ valid(), valid() }, { 'NPC "Tester": duplicate id' })
	end,
	["start: must name a conversation"] = function()
		expectErrors(broken("start", "nope"), { 'NPC "Tester": "start" names "nope", which is not a conversation' })
	end,
	["empty: no conversations"] = function()
		expectErrors(broken("conversations", {}), {
			'NPC "Tester": "conversations" is empty',
			'NPC "Tester": "start" names "greeting", which is not a conversation',
		})
	end,
	["empty: no lines, or lines with gaps"] = function()
		local message = 'NPC "Tester", conversation "greeting": "lines" must be a non-empty list'
		expectErrors(broken("conversations", { greeting = { lines = {} } }), { message })
		expectErrors(broken("conversations", { greeting = {} }), { message })
		expectErrors(broken("conversations", { greeting = { lines = { [2] = { text = "hi" } } } }), { message })
	end,
	["empty: blank line text"] = function()
		expectErrors(broken("conversations", { greeting = { lines = { { text = "  " } } } }), {
			'NPC "Tester", conversation "greeting", line 1: missing "text"',
		})
	end,
	["wrong types: reported instead of crashing"] = function()
		expectErrors({ "nope" }, { "NPC #1: must be a table" })
		expectErrors(broken("conversations", { greeting = "hi" }), {
			'NPC "Tester", conversation "greeting": must be a table',
		})
		expectErrors(broken("conversations", { greeting = { lines = { "hi" } } }), {
			'NPC "Tester", conversation "greeting", line 1: must be a table',
		})
	end,
}
