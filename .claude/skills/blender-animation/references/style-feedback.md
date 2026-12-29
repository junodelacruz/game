# Style and lessons

Add to this file when the user gives feedback that should apply to later animations.

## What the user likes
- Cartoonish, with clear poses that read from the top-down camera.
- **No gaps between body parts, in any frame.** This matters more than clipping. Where the two conflict, sink the parts into each other slightly, as `SHOULDER_OUT` does.
- **Slight clipping between the character's own body parts is fine** (limbs, torso, head). Fix it only when it is easy to see in the game view at in-game speed, or a part passes well into or through another. Do not change an approved pose to remove slight clipping.
- **The sword and other objects should not clip** into the body or the floor. The sheathed sword while running is an accepted exception (issue #58).
- **No sideways hip shift or tilt.** Disliked in the idle; kept at 0 in the run.
- **Almost no head bob or nod.** 22° of nod was too much; about 4° in total was approved. A small turn with the chest is fine.
- **The hand has no joint, in every animation.** Never rotate `LeftHand` or `RightHand`: the small square turning at the end of the arm looks awkward. Do not re-pose an approved arm to make up for it: straightening the elbow or turning the whole arm was rejected in the sword idle.
- **Fluid over snappy, in both runs.** Holding a pose and then snapping was asked to be smoothed: `SNAP` 1, arms at a near-constant speed with rounded turnarounds (`ARM_ROUND`).
- The run, approved as v9 (`make_run.py` in this skill):
  - The same forward lean as the sword run (20° hips plus 37° chest), with the head looking forward and only slightly down (`HEAD_DOWN` 12).
  - Long strides, with the back leg kicking back at least as far as in the sword run.
  - A slight torso turn around the vertical axis (about 5° each way). 22° (v7) was too much and 2° (v8) was unnoticeable.
  - Wide arm swing with a clearly bent elbow in front (about 38°) and nearly straight behind. Straight elbows were rejected.
  - Bouncy: 0.5 studs of body travel, with a knee squash on landing. `CYCLE` 30.
- The sword run, approved as v10 (`animations/make_sword_run_v10.py`):
  - Leans 20° hips plus 37° chest, with the head tilted 45° down.
  - A slightly quicker leg cycle than the normal run (`CYCLE` 28), still with a thrown-back back leg and a hard landing.
  - The sword shoulder is held back (`CHEST_TURN` -15), and there is no hip shift or tilt.
- Both runs are tuned for `WalkSpeed` 20. A higher `WalkSpeed` speeds up both leg cycles, so lengthen `CYCLE` to match.

## Fixes to keep
| Problem | Fix |
| --- | --- |
| Feet slide, or the seam jerks | Key every frame with linear interpolation. Blender's default curves caused uneven sliding |
| Upper body sways when the chest twists | Twist first, then lean: `rot(lean) @ rot(yaw=twist)` |
| Arms cut into the torso | Tilt the arm outward first, then swing: `rot(swing) @ rot(roll=out)`, plus a small `SHOULDER_OUT` |
| Leg overstretches or the knee locks | Legs ease off at 95% of full length in the air. If the script still stops, raise `HIP_DROP` or shorten the reach |
| Hold and snap | `SNAP` for arms and chest, `SWING` rows for the legs |

## What the build fails on
`scripts/style.py` turns the rules above into limits. The "approved" column is the worst value of idle v3, run v9, sword idle v9 and sword run v10.

| Check | Fails above | Approved |
| --- | --- | --- |
| Hand rotation | 0.1° | 0 |
| Hips: sideways travel | 0.02 studs | 0 |
| Hips: change in side tilt | 0.5° | 0 |
| Head: change in nod | 8° | 5.9° |
| Head: change in height above the hips | 0.40 studs | 0.33 |
| Gap at a joint | 0.05 studs | 0.024 |
| Arm inside torso, head or legs (share of the arm part) | 20% | 8% |
| Arm inside the other arm | 15% | 0 |
| Leg inside torso | 75% | 63% |
| Leg inside the other leg | 15% | 0 |
| Head inside upper torso | 20% | 9% |
| Drawn sword into the body or floor | any | none |

Hips and head are judged on how much they change, so a constant lean or head tilt passes: the sword idle holds its hips 0.10 studs and 2° toward the sword side.

The printed `INTERSECTIONS` lines from `check_loop.py` and `check_idle.py` are only a prompt to look at the renders. The run check always lists the inner thighs; they already touch at rest.

## Reference videos
- Look at every frame of one full loop. A few frames per second is too sparse to see the rhythm.
- Measure loop length, lean, limb angles, and how long poses are held. Propose values next to the current ones before building.
- If a TikTok download fails, `yt-dlp` is probably out of date. A current copy in a temporary folder worked.
- If you cannot see the reference, say so instead of guessing.
