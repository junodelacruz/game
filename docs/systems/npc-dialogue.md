# NPC dialogue

**Owner:** junodelacruz
**Code:** `src/shared/Dialogue/`
**Config:** `src/shared/Config/Npcs/<Id>.luau`
**Studio tags:** none yet

## Purpose
Data and logic for talking to NPCs. Adding or editing an NPC changes data only, never logic.

## How it works
Only the data and logic layer exists: no input, walking, camera, UI, remotes or server code yet.

- `Types`: the shapes of definitions and states.
- `NpcRegistry`: the explicit list of NPCs.
- `NpcValidator`: describes every problem in a list of definitions. The tests run it on all registered NPCs.
- `DialogueState`: a pure state machine. States are frozen, and every change makes a new one.

Conversations are linear. These files use relative string requires and no Roblox APIs, so they load under
both Lune and Studio.

### Adding an NPC
1. Create `src/shared/Config/Npcs/<Id>.luau`. The file name must equal `id`.

```lua
--!strict
local Types = require("../../Dialogue/Types")

local Smith: Types.NpcDefinition = {
	id = "Smith",
	displayName = "Smith",
	confirmText = "Speak with the smith?", -- optional, default "Talk to <displayName>?"
	start = "greeting",
	conversations = {
		greeting = { lines = { { text = "Hello." } } },
	},
}

return Smith
```

2. Add `require("../Config/Npcs/Smith")` to the list in `NpcRegistry`. This is a list entry, not logic.
3. Run `lune run tests/run`. It reports invalid fields, duplicate ids and unregistered files.

### Functions the client will call
| Function | Returns |
| -------- | ------- |
| `NpcRegistry.get(id)` | The definition, or `nil` for an unknown id |
| `DialogueState.new(npc)` | A state in phase `new` |
| `DialogueState.apply(state, action, npc)` | The next state, or the same table if the action does not apply |
| `DialogueState.currentLine(state, npc)` | The line to show, or `nil` when not `talking` |
| `DialogueState.confirmText(npc)` | The confirmation question |

A state is `{ phase, conversation, line }`.

| Phase | Action | Next phase |
| ----- | ------ | ---------- |
| `new` | `open` | `confirming` |
| `confirming` | `accept` | `talking`, first line |
| `confirming` | `decline` | `closed` |
| `talking` | `advance` | `talking` on the next line, or `finished` after the last |
| `finished` | `talkAgain` | `talking`, first line |
| any but `closed` | `close` | `closed` |

`closed` is final. To talk again after closing, start with `DialogueState.new(npc)`.

### Extending
Choices, quests or rewards become new optional fields, so existing NPC files stay as they are. Add each field to
`Types` and to the allowed field lists in `NpcValidator`, which rejects unknown fields to catch typos.

## Remotes
None. If a conversation ever grants something, the server must track it and validate the request itself; a
client's dialogue state proves nothing.

## Open questions
- How will a Studio model say which NPC it is? Likely a tag plus an attribute holding the id.
