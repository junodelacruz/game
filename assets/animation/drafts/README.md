# Draft combat animations (#115, #86)

**Not approved, not published, not wired into the game.** The `blender-animation` skill normally stops for approval at
each stage; these were made in one unattended run, so nothing here counts as approved.

Outputs are in the git-ignored `animations/drafts115/` of the machine that built them: `previews/` (GIF at game speed,
`_slow` at quarter speed, `_sheet.png` contact sheet), `export/` (`.rbxmx` and FBX) and one `.blend` for each clip.
Columns in every preview: game camera, right side, front.

## Attacks

| Preview | What it shows |
| ------- | ------------- |
| `combo_chain` | All four attacks chained as in game: current, B, A |
| `attack1` to `attack4` | One attack each: current, B, A |

- **B, drop-in:** the hit, end, chain, stop and step frames of the current clips, so `Config/Attack.luau` does not
  change. Deeper crouch and coil, more lean into the hit, and the blade crosses in 2 frames (3 in attack 3).
- **A, weighty:** the wind-up is 4 frames longer (6 on the finisher) and eases in, then the same cut.

| Attack | Hit, now and B | Hit, A | Can chain, now and B | Can chain, A | Length, now and B | Length, A |
| ------ | -------------- | ------ | -------------------- | ------------ | ----------------- | --------- |
| 1 | 0.30 s | 0.43 s | 0.53 s | 0.67 s | 0.87 s | 1.00 s |
| 2 | 0.30 s | 0.43 s | 0.53 s | 0.67 s | 0.87 s | 1.00 s |
| 3 | 0.33 s | 0.47 s | 0.57 s | 0.70 s | 0.90 s | 1.03 s |
| 4 | 0.37 s | 0.57 s | - | - | 1.07 s | 1.27 s |

A follows "big, slow wind-up" in `docs/design.md`. It goes against the older note in the skill's `style-feedback.md`
("snap into the wind-up in 1-2 frames"), and it answers a click later. That is the choice to make.

Markers moved with the cut, so effects start at different times than now: see `export.sh`. Before using either set
for the enemy too, recheck `swing.strikeTime`, which counts on the time from `SlashStart` to the hit.

## Guard, parry and reactions

| Clip | Length | Timing | Preview |
| ---- | ------ | ------ | ------- |
| `guard_raise` | 0.23 s | From the sword idle into the guard | `guard_and_parry` |
| `guard_hold` | 1.60 s, loops | A small breath | `guard_and_parry` |
| `parry` | 0.53 s | From the guard; deflecting by 0.10 s, held to 0.20 s, then back | `guard_and_parry` |
| `block_hit` | 0.30 s | A blocked blow drives the guard back; peak at 0.07 s | `guard_and_parry` |
| `flinch_front`, `flinch_left`, `flinch_right` | 0.30 s | Peak at 0.07 s; the same length as the enemy's `flinch.duration` | `hit_reactions` |
| `stagger` | 0.60 s | A heavy hit: reels back by 0.10 s, sinks, recovers | `hit_reactions` |
| `parried` | 0.60 s | The attacker's blade is thrown back and they are open until 0.33 s | `hit_reactions` |

All are full body. A player who keeps moving needs versions without the legs; those were not made.

## Style check results

| Clips | Result |
| ----- | ------ |
| Attacks 1 and 2 (A and B), the flinches, stagger, parried | Pass |
| Attack 3 (A and B) | Left hand overlaps the right forearm, 0.48 (the current clip: 0.47, accepted) |
| Attack 4 (A and B) | The same overlap, 0.40 (current: 0.38), and the left hand 0.32 into the chest for half a frame |
| `guard_hold`, `block_hit` | The two-handed grip overlap, 0.40; `block_hit` also 0.17 for the other hand |
| `guard_raise` | The same, and the left arm up to 0.47 into the torso for a few frames while it reaches for the handle |
| `parry` | The hands overlap 0.44 on the way back, and the blade grazes the left upper arm for a quarter frame |

Not tested in Studio, and nothing was checked layered over a run.

## Rebuild

In Git Bash, with Blender 5.3 and Python with Pillow:

```sh
bash build_attacks.sh <out folder>
bash build_react.sh <out folder>
bash render_attacks.sh <out folder> <folder with the current combo1_v1.blend to combo4_v1.blend>
bash render_react.sh <out folder>
bash export.sh <out folder>
```

`combo_pose.py`, `combo_keys_v1.py`, `make_combo_v1.py` and `make_sword_attack1_v3.py` are unchanged copies of the
scripts behind the current combo, which were only in one machine's `animations/`.
