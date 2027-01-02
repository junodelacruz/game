# Style and lessons

Add to this file when the user gives feedback that should apply to later animations.

Clips named below were approved under the old headless workflow. Every clip is being redone live in Blender: keep what
these lines say about taste, and do not treat the old poses as fixed.

## What made the finisher and deaths work (approved 2027-01-01, "so much better")
- **The weight moves first.** Hips, then chest, then the arm and the blade. Feet follow the weight: a step is taken because the body is about to fall.
- Copy the order and the weight of the user's video, not only its poses. Poses placed by eye were rejected: "there is no weight, momentum, or anything".
- Speed contrast: a strike of 3 to 5 frames between slow, heavy parts. Long holds stay alive with small strain movements.
- Hands on targets in the world, so a planted blade or hand stays put while the body moves around it. For a body that staggers, they ride the chest.
- A stab and its pull run on one straight line, with the elbow on the same side all the way: "rapidly STRAIGHT".
- A hurt body folds, clutches, and takes one or two small, heavy catch-steps. More steps "looks like hes dancing". Then the knees hit, it kneels for a moment, and it tips over.

## The combo, charge and dash (approved 2027-01-01, #216, each at the first showing)
- Each cut starts with the weight: sink onto the back leg, step, and let hips, chest, arm and blade unfold over the landing foot, which lands 1 frame before the hit.
- Every attack starts from the pose the last one holds, so the chain never passes through the idle.
- The user acted 2 to 3 times slower than the game. Keep the order, tighten the time, and keep the game's hit times.
- No video is needed for a clip built from approved ones: the charge, release and dash reuse the combo's wind-up, cuts and the finisher's straight stab.

## The guard (approved 2027-01-01, #216, at the first showing)
- Built from Meshy clips the user gave for "the correct weight and momentum and idea", not their exact poses. The stance was mirrored, because our sword hand is the right one and the idle's right foot leads.
- A blow on the guard drives the hips back and folds the chest over them. A broken guard twists the body and throws both arms back, then one heavy step catches it.
- Author a clip at the length the game plays it. A 0.8 s break stretched over a 2 s stun made its 3-frame smash slow.
- `setup.solo("chest")`, with the hands riding the chest, ended the arm flips where the chest turns far. Place hard ones with `cR` and `cL`.

## The Swordsman's attacks (approved 2027-01-01, #216, at the first showing)
- Whole-body attacks for an enemy too, built from the approved combo and finisher, without a video.
- An enemy runs during its wind-up, so its legs are a clip of their own that waits. A track whose weight reached 0 does not
  come back with `AdjustWeight`: stop it and play it again.

## Idles, runs, strafes, starts, stops and turns (approved 2027-01-01, #216)
- The weight came from Meshy library clips the user picked (Run Fast, Run Sharp Turn Right, BackLeft Run), measured and not copied.
- Both runs are 24 frames now, with the feet down about half the time: the old 28 and 30 floated. They replace the v7 and v10 runs below.
- One step to start and one brake to stop was sent back: "need more in betweens and acceleration, more physical steps".
  Start and stop take three steps, and **the game's speed-up is part of the clip**: key planted feet on the ground the root really covers.
- Arms in a run: key the swing and the elbow bend on every frame, not the fist, or the arm stretches and flips as it passes the body.

## The draw, sheathe and dodge roll (approved 2027-01-02, #216, each at the first showing)
- The references were a game clip the user saved (sheathe) and Meshy's Roll Dodge 1, used for order and weight, not copied frame by frame.
  Watch a Meshy clip by decoding its preview picture in the browser, every frame on one sheet.
- The draw is the sheathe's path the other way, faster. Only the right arm is exported, so the body keeps standing or running.
- The sword in the fist meets its place on the back exactly (`swap.on_back`), and the hand rests there a frame on both sides of the swap.
- A blade that swings far spins in the fist if its edge is keyed by eye: let the swing carry the edge along and share out what is left (`swap.steady`).
- A tumble is posed in angles on the body and turned into controls on every frame, and the lowest part sets the height (`roll.py`).
  The roll is now a shoulder roll with the legs open overhead, no longer the tight cannonball below.

## What the user likes
- Cartoonish, with clear poses that read from the top-down camera.
- **No gaps between body parts, in any frame.** This matters more than clipping. Where the two conflict, sink the parts into each other slightly.
- **Slight clipping between the character's own body parts is fine** (limbs, torso, head). Fix it only when it is easy to see in the game view at in-game speed, or a part passes well into or through another. Do not change an approved pose to remove slight clipping.
- **Flipping arms, poses that are not reached, gaps and sword clipping are always failures** (2026-12-31: "some amount of body clipping is allowed. but the flipping arms and whatnot shouldnt be"). Body clipping only blocks a preview when heavy, or while the arm is still turning.
- **The sword and other objects should not clip** into the body or the floor. The sheathed sword while running is an accepted exception (issue #58).
- **No sideways hip shift or tilt.** Disliked in the idle; kept at 0 in the run.
- **Almost no head bob or nod.** 22° of nod was too much; about 4° in total was approved. A small turn with the chest is fine.
- **The hand has no joint, in every animation.** Never rotate `LeftHand` or `RightHand`: the small square turning at the end of the arm looks awkward. Do not re-pose an approved arm to make up for it: straightening the elbow or turning the whole arm was rejected in the sword idle.
- **The foot may rotate at the ankle.** Keep soles flat, or roll them heel to toe, so stances stay as wide as posed. A rule fixing the foot to the shin was tried and dropped (2026-12-30): it pulled the feet together and shrank an attack's lunge.
- **The whole body leans the way it travels** when moving sideways or backward, about 18-19°, and the free arm swings little (12-15° each way). Sideways, the far foot crosses in front of the near one.
- **Fluid over snappy, in both runs.** Holding a pose and then snapping was asked to be smoothed: arms at a near-constant speed with rounded turnarounds.
- **Attacks are snappy, not fluid** (2026-12-30; the runs stay fluid). The clip the user likes: snap into the wind-up in 1-2 frames, drift in it for about 5, strike in 3-4, then hold the end pose for about 6. A hit about every 16 frames.
- **The hips and legs turn with the torso in an attack**, and the sword must look heavy: wind up, accelerate, overshoot, settle. Turning only the chest and arm was rejected.
- **Do not lock the arm in one shape and turn the body under it.** That sweep looked like the arm flipping (combo attack 2, v3, rejected).
- The run is v7. It replaced v9 to lean less (issue #70):
  - Leans 16° hips plus 19° chest (35° in total; v9 had 57°), less than the sword run, so drawing the sword while running changes the lean.
  - The head mostly stays level with no extra downward tilt.
  - The chest turns 25 against the hips. This was once judged too much (v9 used 9, and 2 in v8 was unnoticeable), but it came back with v7.
  - Shorter strides than the sword run.
  - Arms swing 70° each way with the elbow bent 24°, give or take 14°. Straight elbows were rejected.
  - Bouncy: 0.5 studs of body travel, with a knee squash on landing. 30 frames a cycle.
- The sword run, approved as v10 (`animations/sword_run_v10.blend`):
  - Leans 20° hips plus 37° chest, with the head tilted 45° down.
  - A slightly quicker leg cycle than the normal run (28 frames), still with a thrown-back back leg and a hard landing.
  - The sword shoulder is held back 15°, and there is no hip shift or tilt.
- The draw and sheathe, v2 (same motion as the approved v1, with the grip moved to where the sword really is in Studio):
  - Only the right arm moves, so the body keeps idling or running. Draw 0.6 s, sheathe 0.83 s (v3 slowed the return).
  - The forearm twists up to 30° at the grip, which keeps the handle out of the upper arm. The hand still never rotates.
  - Accepted: while running, the sword cuts into the head, hips and left leg for 2-3 frames around the swap, because it is where it sits when sheathed (as in issue #58).
- The sword attack, v3 (`animations/sword_attack_v3.blend`), a 0.8 s diagonal slash:
  - A fast strike (3 frames) is right for an attack, with everything around it smooth.
  - **A standing attack needs leg movement and a step.** An upper-body-only plan was sent back for this. Feet stay planted because the game pushes the root forward.
  - The running version keys only the chest, head and arms, over the run's own legs.
  - Accepted: the running version fails head nod (29°) and bob (0.88 studs), because the body straightens out of the run's lean to swing.
- The dodge roll, v1 (`animations/roll_v1.blend`): a 0.5 s shoulder roll, curled tight like a cannonball, with the free arm guarding the head.
  - Accepted: it fails hip tilt, head nod and head bob, as any tumble does, and the guard arm sits 23% inside the torso or head.
- Both runs are tuned for `WalkSpeed` 20. A higher `WalkSpeed` speeds up both leg cycles, so lengthen the cycle to match.

## Record
One row after each approval, to see whether rounds are going down.

| Animation | Review rounds | Changed from the first version shown to the approved one |
| --- | --- | --- |
| Finisher attacker, finished enemy, and death, live in Blender (#209, #194) | 1 (after 6 rejected or unfinished versions of the old workflow) | Nothing |
| Combo attack 1, live in Blender (#216) | 1 | Nothing. Its `FootDown` moved from frame 9 to 8, where the foot lands |
| Combo attacks 2 to 4, live in Blender (#216) | 1 | Nothing. Accepted: up to 30% of an arm part in the body where both hands hold the sword, and back toes that drag |
| Charge hold, charged release and dash swing, live in Blender (#216) | 1 | Nothing. Accepted: feet that slide up to 0.36 studs in the lunges, and up to 34% arm overlap |
| Guard raise, hold, block hit, parry and guard break, live in Blender (#216) | 1 | Nothing. Accepted: back foot slides up to 0.07 studs |
| Flinches, stagger and parried, live in Blender (#216) | 1 | Nothing. Built without a video, from the approved guard clips |
| The Swordsman's seven attacks, live in Blender (#216) | 1 | Nothing. Accepted: a sword arm that turns 58° in the frame after the quick slash's hit, and a left arm up to 53% in the body in the heavy thrust's two-handed wind-up |
| Turn steps, left and right, v1 (#207) | 1 | Nothing |
| Draw and sheathe, v2 | not counted | Grip moved to where the sword really is in Studio |
| Sheathe, v3 (#95) | 1 | The return from the grip to the side takes 4 frames longer (0.83 s in all), because the arm whipped back |
| Combo attack 1, v3 (#50) | 4 | Wind-up eases in slower so the sword feels heavy (strike 2 frames later); follow-through and chain pose back to the key-pose height once feet could rotate again |
| Dodge roll, v1 (#79) | 4 | A tight cannonball tuck, and the left forearm braced across the face from before the roll to the landing |
| Combo attacks 1 to 4, combo v1 (#50) | 2 (after 4 on an attack 2 that was dropped) | Nothing between the first motion shown and the approved one. The dropped version was built from descriptions; this one from videos of the user doing the attacks |
| | | Accepted: with two hands on the handle, the left hand overlaps the right forearm (attacks 3 and 4, up to 0.47) |
| Draw, sheathe and dodge roll, live in Blender (#216) | 1 | Nothing. Accepted: an upper arm that turns up to 57° in a frame, and a left hand 23% in the body at frame 4 of the roll |
| Locomotion, 13 clips (#216) | 2 | Run start and stop went from one step to three, with a slower speed-up in the game |

## Mistakes not to repeat
| Mistake | Instead |
| --- | --- |
| Arms flipped between poses, or an elbow bent the wrong way | Say where each elbow points on every arm key, and keep it on one side through a strike. Look from the front and side as well |
| The free arm flipped 100° or more in a frame: its elbow direction was nearly in line with the arm, or the arm was almost straight | Keep the elbow direction across the arm and the arm bent. Give a free hand in the chest's space (`cL`), not the world's |
| Arms came out uneven because they were keyed against an old chest | `controls.clip` keys the body first; keep `body_first` on |
| A blade's sharp side drifted off the swing | The sharp side is the convex one. Give the edge direction on every key of a cut |
| An overhead cut ended out to the side; a described overhead never went overhead | Compare the picture with the plan at each named pose |
| The sword was hidden behind the body from the combat camera | Check that camera. It looks along the character's facing, so height, width, torso turn and the sword's place show; leaning forward barely does |
| The free or second arm could not reach overhead; the arms are short | Make a big overhead one-handed, with the free arm countering |
| The upper body swayed when the chest twisted | Twist first, then lean |
| A body or sword sank through the floor | `checks.run`, and `drag_sword` for a hanging blade |
| A failing clip was reported as passing, or results came from an older version | Run the checks on the exact clip shown, and name every fault left |
| A clip looked fine in Blender and too small in the game | See it in Studio before the merge |
| Inventing a motion from a description took 4 rounds; one from the user's video took 2 | Ask for a video |

## Reference videos
- Look at every frame of one full loop. A few frames per second is too sparse to see the rhythm.
- Measure loop length, lean, limb angles, and how long poses are held. Propose values next to the current ones before building.
- If a TikTok download fails, `yt-dlp` is probably out of date. A current copy in a temporary folder worked.
- If you cannot see the reference, say so instead of guessing.
