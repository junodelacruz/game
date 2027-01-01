# NPC dialogue

**Owner:** junodelacruz
**Code:** `src/shared/Dialogue/`, `src/client/Interaction/`, `src/client/UI/DialogueView.luau`,
`src/client/DialogueCamera/`, `src/client/Camera/`
**Config:** `src/shared/Config/Npcs/<Id>.luau`, `src/shared/Config/Interaction.luau`,
`src/shared/Config/DialogueCamera.luau`, `src/shared/Config/Camera.luau`
**Studio tags:** `NPC` on the Model, with a string attribute `NpcId`

## Purpose
Players right-click or tap an NPC, run to it and talk; in combat they press E. Adding or editing an NPC changes data only, never logic.

## How it works
Client only: dialogue has no remotes or server code of its own.

Shared data and logic:

- `Types`: the shapes of definitions and states.
- `NpcRegistry`: the explicit list of NPCs.
- `NpcValidator`: describes every problem in a list of definitions. The tests run it on all registered NPCs.
- `DialogueState`: a pure state machine. States are frozen, and every change makes a new one.

Conversations are linear. These files use relative string requires and no Roblox APIs, so they load under
both Lune and Studio.

Client:

- `NpcInteraction`: the one controller for every NPC. It holds at most one session.
- `TapInput`: touch input only. Right clicks arrive through `ClickToMove`'s click claim.
- `NpcPicker`: finds the NPC under a click and the places to stand next to it.
- `InteractionLogic`: the pure decisions, with the tests.
- `HoverHighlight`: finds what a right click would pick. See below.
- `TalkHint`: the temporary "E Talk" hint used in combat.
- `DialogueView`: draws a box built in Studio and found by its tags (`hud.md`), or a temporary placeholder built in code.

### Interaction rules
- Solid parts block a click on an NPC. Characters and non-collidable parts do not.
- The character runs to a point near the NPC, trying the nearest first, because the NPC's own body can block a path
  to its center. If none works, it stops and nothing is shown.
- The question opens within `range` and with a clear line to the NPC, so never through a wall.
- A ground click or the thumbstick ends the approach or the question. Clicking another NPC switches to it.
- While `talking` or `finished`, right-click movement and the thumbstick are off.
- Death, or removing the NPC or its tag, closes everything and turns the controls back on.
- Entering [combat mode](combat-mode.md) closes whatever is open. Inside it, NPCs are talked to as below.

### Talking in combat
Keyboard and mouse only: touch and gamepad players keep clicking, as their controls do not change in combat.

- A hint, `E Talk`, floats over an NPC that is within `range`, in clear sight and within `lookAngle` of where the
  camera faces. With several, the one nearest the middle gets it. The mouse stays locked.
- `talkKey` starts the conversation at once: no walk and no "Talk to...?" question, because pressing the key on the
  hint is already deliberate. Right click and hover do nothing.
- There is no hint and the key does nothing during an attack, charge, roll or guard.
- The dialogue camera takes over and the cursor is free. Afterwards the combat camera returns with the same view and
  cursor mode as before.
- Taking damage closes the conversation, so nobody is hit while held in place.
- The sword is sheathed as in any conversation and is not drawn again; press the draw key.
- If combat ends during the conversation, it carries on and closes to the top-down view.

### Hover highlight
On desktop, the outline of the NPC under the mouse turns white. `HoverHighlight.start(pick, isSuppressed)` knows nothing about
NPCs: `pick` returns the model under a ray. To highlight other objects later, pass a picker that also returns them.

- The ray comes from `ClickToMove.pickRay` and the NPC from `NpcPicker.pick`, the same as a right click, so walls
  block it and UI hides it.
- Nothing counts as hovered while `talking` or `finished`, or during a middle mouse camera drag.
- It is checked every frame, so an NPC that moves or disappears under a still mouse is handled.
- `Outlines` draws it, and the color is in `Config/Outline`. See `docs/systems/outlines.md`.
- There are no unit tests for it: it has no logic of its own beyond Roblox calls.

### Dialogue camera
`DialogueCamera` listens to `started` and `ended` and knows no dialogue rules. The camera glides to an
over-the-shoulder shot and back to the view it came from: top-down, with its yaw and zoom, or the combat camera.

Camera, shared by all modes (`src/client/Camera/`):

- `CameraController`: the only code that moves the camera. Each mode is registered with an `update` function that
  returns the view it wants, and `setMode` glides to it from wherever the camera is. A new mode, such as combat,
  registers the same way.
- `GlideLogic`: pure easing, angles and glide paths, with tests.
- `ViewProbe`: finds everything visible between two points.
- `LocalVisibility`: hides and fades on this client. Callers name what is hidden right now, and everything else is
  restored, so a missed event cannot leave something hidden.

Conversation (`src/client/DialogueCamera/`):

- `ShotFraming`: pure geometry of the shots and what is on screen, with tests that use the real config.
- `ShotSelector`: pure rules for choosing and changing shots, with tests.
- `Facing`: turns the player and NPC toward each other, and the NPC back.

Choosing a shot:

- Shots are tried in the order of `shots` in the config, over the right shoulder and then the left. The first that
  shows both characters without a blocker is used.
- Heads, chests and shoulders must be clear and above the dialogue box. Legs may be behind the box or a counter.
- If none is clear, the best one is used and its blockers are made transparent on this client.
- During a conversation, a shot changes only after being blocked for `blockedDelay`, and at most once per
  `minShotTime`. A clear shot is never left, so the camera does not go back and forth.
- A search that finds nothing better also waits `minShotTime` before the next one, because it casts many rays.
- A glide tries a straight path, then raised and sideways ones. If all are blocked, it fades what it passes through.

Good to know:

- Other players see the player turn, because each client controls its own character. Only the NPC's turn is local.
- Chat bubbles are off during a conversation, or they would float above hidden players. The chat window still works.
- `dialogueBoxHeight` must match the box in `DialogueView`. Update it when a Studio box replaces it.
- Terrain cannot be made transparent, so a shot blocked by it is a last resort.
- Visible parts with `CanQuery` off cannot be detected. Leave it on for anything large enough to block a view.

### Touch (deferred)
Mobile and touch are deferred. The code is in place but has never been run, so treat it as untested.
Known problems, found by reading the code:

- Tapping an NPC while the thumbstick is held starts an approach that is cancelled on the next frame.
- A tap on Roblox's own UI (such as chat) inside the thumbstick's area can also reach an NPC behind it, because
  Roblox reports every touch there as used by UI.
- A tap that moves a few pixels may also turn the camera slightly.
- Unverified: Roblox's touch controls may stop the walk to a tapped NPC, or interfere with locking the thumbstick.
- Unverified: the placeholder box has not been sized or placed for phones, and overlaps the thumbstick area.

### Events
`NpcInteraction.started` and `NpcInteraction.ended` fire with `(npcId, model)`. `started` fires on Yes, not when the
question opens. `ended` fires once per `started`, whatever closed the conversation. Talk again fires neither.
`DialogueCamera`, `SwordInput` and `PlayModeController` listen to them. `isTalking()` says whether one is on; the
dodge and guard use it to stay off.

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
4. In Studio, tag the Model `NPC` and give it a string attribute `NpcId` equal to `id`. With an unknown id the
   client warns once and the model cannot be talked to.

### Functions the client calls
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
None for dialogue itself. `SwordInput` tells the server when a conversation starts and ends, so the sword is
sheathed; see `docs/systems/sword.md`. The server takes that on trust. If a conversation ever grants something, the server must track it and validate the request itself; a
client's dialogue state proves nothing.
