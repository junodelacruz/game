# Style and lessons

Add to this file when the user gives feedback that should apply to later animations.

## What the user likes
- Cartoonish, with clear poses that read from the top-down camera.
- **No sideways hip shift or tilt.** Disliked in the idle; kept at 0 in the run.
- **Almost no head bob or nod.** 22° of nod was too much; about 4° in total was approved. A small turn with the chest is fine.
- **The hand has no joint, in every animation.** Never rotate `LeftHand` or `RightHand`: the small square turning at the end of the arm looks awkward. Do not re-pose an approved arm to make up for it: straightening the elbow or turning the whole arm was rejected in the sword idle.
- The run, approved as v5:
  - Strong forward lean (35°) and long, slow strides. An even jog (v1, v2) was rejected.
  - Holds the wide split in the air, then snaps the legs through while a foot is planted.
  - Bouncy: 0.5 studs of body travel, with a knee squash on landing.
  - Arms swing far back (45° behind the torso), nearly straight.
- The sword run, approved as v9 (`animations/make_sword_run_v9.py`):
  - Leans further than the normal run (20° hips plus 37° chest), with the head tilted 45° down.
  - A quicker leg cycle than the normal run (`CYCLE` 20), still with a thrown-back back leg and a hard landing.
  - The sword shoulder is held back (`CHEST_TURN` -15), and there is no hip shift or tilt.

## Fixes to keep
| Problem | Fix |
| --- | --- |
| Feet slide, or the seam jerks | Key every frame with linear interpolation. Blender's default curves caused uneven sliding |
| Upper body sways when the chest twists | Twist first, then lean: `rot(lean) @ rot(yaw=twist)` |
| Arms cut into the torso | Tilt the arm outward first, then swing: `rot(swing) @ rot(roll=out)`, plus a small `SHOULDER_OUT` |
| Leg overstretches or the knee locks | Legs ease off at 95% of full length in the air. If the script still stops, raise `HIP_DROP` or shorten the reach |
| Hold and snap | `SNAP` for arms and chest, `SWING` rows for the legs |

The run check always lists the inner thighs as overlapping. They already touch at rest and it does not show in renders, so it was accepted.

## Reference videos
- Look at every frame of one full loop. A few frames per second is too sparse to see the rhythm.
- Measure loop length, lean, limb angles, and how long poses are held. Propose values next to the current ones before building.
- If a TikTok download fails, `yt-dlp` is probably out of date. A current copy in a temporary folder worked.
- If you cannot see the reference, say so instead of guessing.
