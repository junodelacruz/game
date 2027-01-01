# Sound Style

Realistic and physical: real recordings, layered. The picture is stylized and inked; the sound is not. It gives the
flat shapes their weight.

**Status:** the attack sounds are approved and in the game (issue #84). How they play: `docs/systems/attack-vfx.md`.

## Choices
- **Start from recordings, not synthesis.** A first set made from sine waves and noise was rejected as cartoony and
  unrealistic. The one synthetic part allowed is moving air, which is noise in real life too.
- **Reference:** a five-second clip of sword fighting from Ghost of Tsushima. It is for comparison only: never copy, cut up or
  commit it, because the recording belongs to the game's makers.
- **No cartoon signs:** no falling pitch, no clean tones, no clicks or pops, no long ringing "shing", no squeaks, no heavy distortion.
- **Everything is high-pitched**, not only the steel: the whoosh, the wet cut and the weight too. Recordings play 1.3 to 1.7
  times faster (up to 1.9 for the second steel edge). Slowed-down and normal-speed versions were rejected as too low.
- **Steel is thin and bright**, but still a rough hiss and not a bell: ringing sits about 17 dB under the main layer.
- **Hits are wet, not hard.** They sound like a blade cutting a body, even on the training dummy. Wooden knocks and dry
  punches were rejected. A punch may add weight, but only its low part.
- **Weight is light.** It is rough air around 110-380 Hz, not a bass note, and almost nothing sits under 100 Hz.
- **Every sound has the same light room on it**, so layers from different recordings sit in one place.
- **Uneven on purpose.** Loudness flutters inside a sound, and no two attacks share the same recordings and speed.

## What the reference measures
Share of the energy in one slash. Our sounds copy its order and roughness, but are higher on purpose: half of a swing's
energy sits above about 2.4 kHz, and half of a hit's above about 1.5 kHz.

| Band | Reference | What it is |
| --- | --- | --- |
| Under 150 Hz | 40-65% | Weight, moving air |
| 150-600 Hz | 7-17% | The whoosh |
| 600 Hz-2 kHz | 5-26% | Body of the cut |
| 2-6 kHz | 4-22% | Steel |
| Over 6 kHz | 6-14% | Edge, air |

The whoosh comes first, the steel swells behind it over about 0.15 s, and the tail takes another 0.3 s or so.

## Layers
The same idea as the visual effects (`docs/systems/attack-vfx.md`): every sound is built from layers, each with one job.

| Layer | Swing | Hit |
| --- | --- | --- |
| Core | Steel sliding through air | Steel biting |
| Form | Whoosh, with a recorded swish in it | The wet cut opening, the loudest layer |
| Weight | Low, rough air | The low part of a body blow |
| Motion | A second, later and higher steel edge | - |
| Contact | - | The slap of wet cloth on a body |
| Debris | - | Wet drag as the blade leaves |
| Tail | Faint blade ring and the room | Low air, faint ring and the room |

## The combo
- Attacks 1 to 3 differ in recording and speed, not in size, so the combo does not repeat itself.
- The finisher is a little lower than the others, and about 1.4 times longer, and its cut opens twice.
- Swings are mixed quieter than hits: a miss must feel lighter than a hit.
- A swing is loudest within about 0.1 s, the time from `SlashStart` to the hit, so the hit lands on top of it.

## Block and parry
`block2` and `parry3` are approved (issue #162). Built by `assets/sounds/guard/build_guard_sounds.py`.

- A **block** is a short, heavy clack: two edges meeting, a dull knock and the low part of a thwack. No wet layers.
- A **parry** is brighter, about twice as long and louder: a sharp bite, the other blade sliding off and a short ring.

## Stun
A long, low impact with a very faint sparkle under it (issue #173). A thump with a whoosh, and a sparkle alone, were
tried first and disliked. The impact is the one sound with real weight and length: slowed recordings, mostly between 90
and 600 Hz so that laptop speakers carry it. The sparkle is single ringing tones filtered out of a metal bottle and
sword blades. The variants are built by `assets/sounds/stun/build_stun_sounds.py`; `stun2` was chosen.

## Finisher
The pierce has a low, heavy "oomf" under the wet cut, to make it uneasy (issue #167): body blows played at about half
speed, mostly 80-260 Hz. It is the exception to light weight above. Draft, not approved.

## Making or changing a sound
1. Use recordings with a CC0 license, and add them to `docs/assets.md`. Creator Store audio is often copied from other
   games; do not use it unless its owner is clear.
2. Change the layers in `assets/sounds/attack/build_attack_sounds.py` and run it.
3. Put the result over a clip of the attack and get it approved by ear **before uploading**: Roblox uploads cannot be deleted.
