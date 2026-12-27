--!strict
local DialogueState = require("./DialogueState")
local Types = require("./Types")

local npc: Types.NpcDefinition = {
	id = "Tester",
	displayName = "Tester",
	start = "greeting",
	conversations = { greeting = { lines = { { text = "one" }, { text = "two" } } } },
}

local ACTIONS: { Types.Action } = { "open", "accept", "decline", "advance", "talkAgain", "close" }

local function expect<T>(actual: T, expected: T, name: string)
	assert(actual == expected, `{name}: expected {tostring(expected)}, got {tostring(actual)}`)
end

local function run(actions: { Types.Action }): Types.State
	local state = DialogueState.new(npc)
	for _, action in actions do
		state = DialogueState.apply(state, action, npc)
	end
	return state
end

local function expectState(state: Types.State, phase: Types.Phase, line: number)
	expect(state.phase, phase, "phase")
	expect(state.line, line, "line")
	expect(state.conversation, "greeting", "conversation")
end

-- Every action not listed must hand back the very same state
local function expectOnly(state: Types.State, allowed: { Types.Action })
	for _, action in ACTIONS do
		if not table.find(allowed, action) then
			expect(DialogueState.apply(state, action, npc), state, `{state.phase} + {action}`)
		end
	end
end

return {
	["new: starts on the start conversation"] = function()
		expectState(run({}), "new", 1)
	end,
	["open: new becomes confirming"] = function()
		expectState(run({ "open" }), "confirming", 1)
	end,
	["accept: starts talking at the first line"] = function()
		local state = run({ "open", "accept" })
		expectState(state, "talking", 1)
		local line = assert(DialogueState.currentLine(state, npc), "no line")
		expect(line.text, "one", "text")
	end,
	["decline: closes"] = function()
		expectState(run({ "open", "decline" }), "closed", 1)
	end,
	["advance: moves to the next line"] = function()
		expectState(run({ "open", "accept", "advance" }), "talking", 2)
	end,
	["advance: finishes after the last line"] = function()
		local state = run({ "open", "accept", "advance", "advance" })
		expectState(state, "finished", 2)
		expect(DialogueState.currentLine(state, npc), nil, "line")
	end,
	["talkAgain: restarts at the first line"] = function()
		expectState(run({ "open", "accept", "advance", "advance", "talkAgain" }), "talking", 1)
	end,
	["close: works from every open state"] = function()
		local paths: { { Types.Action } } = {
			{},
			{ "open" },
			{ "open", "accept" },
			{ "open", "accept", "advance", "advance" },
		}
		for _, path in paths do
			expect(DialogueState.apply(run(path), "close", npc).phase, "closed", "phase")
		end
	end,
	["other actions: leave each state unchanged"] = function()
		expectOnly(run({}), { "open", "close" })
		expectOnly(run({ "open" }), { "accept", "decline", "close" })
		expectOnly(run({ "open", "accept" }), { "advance", "close" })
		expectOnly(run({ "open", "accept", "advance", "advance" }), { "talkAgain", "close" })
		expectOnly(run({ "close" }), {})
	end,
	["apply: never mutates the old state"] = function()
		local before = run({ "open", "accept" })
		DialogueState.apply(before, "advance", npc)
		expectState(before, "talking", 1)
		expect(table.isfrozen(before), true, "frozen")
	end,
	["confirmText: defaults to the display name"] = function()
		expect(DialogueState.confirmText(npc), "Talk to Tester?", "default")
		local custom = table.clone(npc)
		custom.confirmText = "Bother the tester?"
		expect(DialogueState.confirmText(custom), "Bother the tester?", "custom")
	end,
}
