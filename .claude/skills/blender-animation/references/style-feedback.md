# Style and lessons

Add to this file when the user gives feedback that should apply to later animations.

## What the user likes
- **Their approved clips, modified modestly for weight**: arm rotations, footing and timing kept, weight added from the hips, chest turn and crouch. Prefer this to a new motion.
- Motion that follows a video of them doing it (combo 1 to 4: 2 rounds, against 4 on a clip built from descriptions).
- A finisher's sword pull is "rapidly STRAIGHT". A death does not just drop: the enemy stays up a while, staggers, then collapses.
- Cartoonish, with clear poses that read from the top-down camera.
- **No gaps between body parts, in any frame.** This matters more than clipping. Where the two conflict, sink the parts into each other slightly, as `SHOULDER_OUT` does.
- **Slight clipping between the character's own body parts is fine** (limbs, torso, head). Fix it only when it is easy to see in the game view at in-game speed, or a part passes well into or through another. Do not change an approved pose to remove slight clipping.
- **Flipping arms, poses that are not reached, gaps and sword clipping are always failures** (2026-12-31: "some amount of body clipping is allowed. but the flipping arms and whatnot shouldnt be"). Body clipping only blocks a preview when heavy, or while the arm is still turning.
- **The sword and other objects should not clip** into the body or the floor. The sheathed sword while running is an accepted exception (issue #58).
- **No sideways hip shift or tilt.** Disliked in the idle; kept at 0 in the run.
- **Almost no head bob or nod.** 22° of nod was too much; about 4° in total was approved. A small turn with the chest is fine.
- **The hand has no joint, in every animation.** Never rotate `LeftHand` or `RightHand`: the small square turning at the end of the arm looks awkward. Do not re-pose an approved arm to make up for it: straightening the elbow or turning the whole arm was rejected in the sword idle.
- **The foot may rotate at the ankle.** Keep soles flat, or roll them heel to toe, so stances stay as wide as posed. A rule fixing the foot to the shin was tried and dropped (2026-12-30): it pulled the feet together and shrank an attack's lunge.
- **The whole body leans the way it travels** when moving sideways or backward, about 18-19°, and the free arm swings little (12-15° each way). Sideways, the far foot crosses in front of the near one.
- **Fluid over snappy, in both runs.** Holding a pose and then snapping was asked to be smoothed: `SNAP` 1, arms at a near-constant speed with rounded turnarounds (`ARM_ROUND`).
- **Attacks are snappy, not fluid** (2026-12-30; the runs stay fluid). The clip the user likes: snap into the wind-up in 1-2 frames, drift in it for about 5, strike in 3-4, then hold the end pose for about 6. A hit about every 16 frames.
- **The hips and legs turn with the torso in an attack**, and the sword must look heavy: wind up, accelerate, overshoot, settle. Turning only the chest and arm was rejected.
- **Do not lock the arm in one shape and turn the body under it.** That sweep looked like the arm flipping (combo attack 2, v3, rejected).
- The run is v7 (`make_run.py` in this skill). It replaced v9 to lean less (issue #70):
  - Leans 16° hips plus 19° chest (35° in total; v9 had 57°), less than the sword run, so drawing the sword while running changes the lean.
  - The head mostly stays level (`HEAD_LEVEL` 0.85), with no extra downward tilt.
  - The chest turns `CHEST_TWIST` 25 against the hips. This was once judged too much (v9 used 9, and 2 in v8 was unnoticeable), but it came back with v7.
  - Shorter strides than the sword run.
  - Arms swing 70° each way with the elbow bent 24°, give or take 14°. Straight elbows were rejected.
  - Bouncy: 0.5 studs of body travel, with a knee squash on landing. `CYCLE` 30.
- The sword run, approved as v10 (`animations/make_sword_run_v10.py`):
  - Leans 20° hips plus 37° chest, with the head tilted 45° down.
  - A slightly quicker leg cycle than the normal run (`CYCLE` 28), still with a thrown-back back leg and a hard landing.
  - The sword shoulder is held back (`CHEST_TURN` -15), and there is no hip shift or tilt.
- The draw and sheathe, v2 (`make_sword_swap.py`; same motion as the approved v1, with the grip moved to where the sword really is in Studio):
  - Only the right arm moves, so the body keeps idling or running. Draw 0.6 s, sheathe 0.83 s (v3 slowed the return).
  - The forearm twists up to 30° at the grip, which keeps the handle out of the upper arm. The hand still never rotates.
  - Accepted: while running, the sword cuts into the head, hips and left leg for 2-3 frames around the swap, because it is where it sits when sheathed (as in issue #58). `build_clip.sh` prints these as `ACCEPTED`; any `FAIL` is a real failure.
- The sword attack, v3 (`animations/make_sword_attack_v3.py`), a 0.8 s diagonal slash:
  - A fast strike (3 frames) is right for an attack, with everything around it smooth.
  - **A standing attack needs leg movement and a step.** An upper-body-only plan was sent back for this. Feet stay planted because the game pushes the root forward along `ADVANCE`.
  - The running version keys only the chest, head and arms, over the run's own legs.
  - Accepted: the running version fails head nod (29°) and bob (0.88 studs), because the body straightens out of the run's lean to swing.
- The dodge roll, v1 (`animations/make_roll_v1.py`): a 0.5 s shoulder roll, curled tight like a cannonball, with the free arm guarding the head.
  - Accepted: it fails hip tilt, head nod and head bob, as any tumble does, and the guard arm sits 23% inside the torso or head.
- Both runs are tuned for `WalkSpeed` 20. A higher `WalkSpeed` speeds up both leg cycles, so lengthen `CYCLE` to match.

## Record
One row after each approval, to see whether rounds are going down.

| Animation | Review rounds | Changed from the first version shown to the approved one |
| --- | --- | --- |
| Turn steps, left and right, v1 (#207) | 1 | Nothing |
| Draw and sheathe, v2 | not counted | Grip moved to where the sword really is in Studio |
| Sheathe, v3 (#95) | 1 | The return from the grip to the side takes 4 frames longer (0.83 s in all), because the arm whipped back |
| Combo attack 1, v3 (#50) | 4 | Wind-up eases in slower so the sword feels heavy (strike 2 frames later); follow-through and chain pose back to the key-pose height once feet could rotate again |
| Dodge roll, v1 (#79) | 4 | A tight cannonball tuck, and the left forearm braced across the face from before the roll to the landing |
| Combo attacks 1 to 4, combo v1 (#50) | 2 (after 4 on an attack 2 that was dropped) | Nothing between the first motion shown and the approved one. The dropped version was built from descriptions; this one from videos of the user doing the attacks |
| | | Accepted: with two hands on the handle, the left hand overlaps the right forearm (attacks 3 and 4, up to 0.47) |

## Fixes to keep
| Problem | Fix |
| --- | --- |
| Feet slide, or the seam jerks | Key every frame with linear interpolation. Blender's default curves caused uneven sliding |
| Upper body sways when the chest twists | Twist first, then lean: `rot(lean) @ rot(yaw=twist)` |
| Arms cut into the torso | Tilt the arm outward first, then swing: `rot(swing) @ rot(roll=out)`, plus a small `SHOULDER_OUT` |
| Leg overstretches or the knee locks | Legs ease off at 95% of full length in the air. If the script still stops, raise `HIP_DROP` or shorten the reach |
| An arm flips between key poses (reaching for the hand's position on every frame) | Solve each key pose once, then turn every joint the shortest way between them; overshoot past the ends if wanted |
| Two hands cannot go overhead: the arms are short, and cut into the head or each other | Make a big overhead one-handed, the free arm countering, or ask |
| Hold and snap | `SNAP` for arms and chest, `SWING` rows for the legs |

## Mistakes not to repeat
Add a row when the user rejects something a check could have caught, or when you find you reported it wrongly.

| Mistake (#115 drafts, 2026-12-31) | Now |
| --- | --- |
| GIFs were shown while the style checks failed in all four clips | `contact_sheet.py` and `compare_sheet.py` refuse a GIF of a file that did not pass (`gate.py`) |
| Attack 4 was reported as passing. Its log had 10 failures, but only its first 20 lines were read, and they were all notes | Never cut a check log short: print every `FAIL` and `STYLE` line, and quote the `STYLE` line of each clip when reporting |
| Attack 2's and 3's left arms flipped. The 90° `spin` limit missed a flip spread over frames, or just under it | `arm whip` and `arm wander`; `arm in body` already caught the arm going through the chest |
| Attack 4 was described as an overhead and never reached one: the arm solver fell short (`fist misses by` notes) and nothing compared the result with the intention | Declare the pose, `sc["intent"] = "13:overhead;24:sword seen"`, and the build measures it |
| The finisher's sword was hidden behind the body at the landing, seen from the combat camera | Declare `sword seen` on the frames where the blade must read |
| The left elbow bent the wrong way; the arm solver chose it when the elbow's direction lay along the arm. Every check passed | `elbow wrong way`; look at the front and side as well as the combat camera before showing anything |
| "The overhand doesnt go straight down": it ended out to the side | Declare `"13-20:cut down"` on an overhead cut |
| Big new poses and slower timing were rejected: "they look off, unnatural and unrealistic... the originals are better off kept" | Change an approved clip by layering on it: arm rotations, footing and timing stay, and weight comes from the hips, chest turn and crouch |
| The dash's "sharp side isn't front facing throughout the swing": the script aimed the edge only while the blade turned fast, so wind-ups and turnarounds drifted up to 31° | Declare `"1-20:edge leads"` over the whole swing and fix by rolling the sword about its own blade (`sc["sword_turn"]`), which leaves the path alone. The sharp side is the convex one (mesh -X, the same in Studio) |
| A death with a hand-invented stagger: "it just looks like hes dancing" | Ask for a video first; declare `falls` from the first drop |
| A body part sank through the floor and nothing measured it | `below floor` |
| Check results from before a merge were reported, after new checks had arrived | Rerun on the files being shown |
| A failing check was called "same as approved" and the clip offered for approval | Only an accepted failure may be shown, named as such |
| Enemy clips were rendered without their sword, which pointed at the player in game | Set `sc["sword"]` on enemy clips too |
| A clip that looked fine in Blender: the stagger was too small in game | See it in Studio before asking for approval |
| A re-export kept the old file, which was then recorded (`export_rbxmx.py` does not overwrite) | Give each export a new name |
| A key pose change the camera cannot see: it looks along the character's facing, so leaning forward or back barely shows | Make differences in height, width, torso turn and where the sword is on screen |

## What the build fails on
`scripts/style.py` turns the rules above into limits. The arm limits were set on 2026-12-31 from the approved combo, dash, charge, release and sword attack; the clipping tolerance was set from every approved clip, and the combo and dodge roll now only warn where they overlap. A `WARN` blocks nothing: look at the frame, and say so when reporting. The "approved" column is the worst value of idle v3, run v9 (since replaced by v7, which also passes), sword idle v9 and sword run v10.

| Check | Fails above | Approved |
| --- | --- | --- |
| Hand rotation | 0.1° | 0 |
| Hips: sideways travel | 0.02 studs | 0 |
| Hips: change in side tilt | 0.5° | 0 |
| Head: change in nod | 8° | 5.9° |
| Head: change in height above the hips | 0.40 studs | 0.33 |
| Upper arm or forearm turned in one frame | 72° | 70 (the combo) |
| Upper arm's path beyond the straight way, over 6 frames | 105° | 101 (combo attack 3's left arm) |
| Forearm folded outward or back (0° forward, 90° out, 180° back) | 100° | 57° (combo); an unused dash spin draft reaches 135°. The sword arm of a draw or sheathe is not asked, as it reaches to the back |
| A declared pose not reached (`sc["intent"]`) | any | none |
| Sharp edge off the way the blade moves, on `edge leads` frames faster than 0.5 studs a frame | 20° | dash as shipped: 31°; combo cuts: up to 68° (attack 4, a thrust) |
| Gap at a joint | 0.05 studs | 0.024 |
| Arm inside torso, head or legs (share of the arm part) | warn 20%, fail 50% | 23% (roll) |
| Arm turning while over 20% inside | 15° in one frame | 10° (roll) |
| Arm inside the other arm | warn 15%, fail 50% | 47% (combo attack 3) |
| Leg inside torso | 75% | 72% (roll) |
| Leg inside the other leg | warn 15%, fail 50% | 10% |
| Head inside upper torso | warn 20%, fail 50% | 9% |
| A body part below the floor | 0.30 studs | 0.24 (combo lunges) |
| Drawn sword into the body or floor | any | none |

Hips and head are judged on how much they change, so a constant lean or head tilt passes: the sword idle holds its hips 0.10 studs and 2° toward the sword side.

The printed `INTERSECTIONS` lines from `check_loop.py` and `check_idle.py` are only a prompt to look at the renders. The run check always lists the inner thighs; they already touch at rest.

## Accepted limits of the checks
Accepted on 2026-12-30 (issue #66). Look for these in the renders, because the build does not fail on them.

- **A wedge-shaped gap** at a bent joint passes while the two parts still touch. Measuring it was tried: approved bends open joints as far as a fault would.
- **The sheathed sword** is not checked for clipping (issue #58).

## Reference videos
- Look at every frame of one full loop. A few frames per second is too sparse to see the rhythm.
- Measure loop length, lean, limb angles, and how long poses are held. Propose values next to the current ones before building.
- If a TikTok download fails, `yt-dlp` is probably out of date. A current copy in a temporary folder worked.
- If you cannot see the reference, say so instead of guessing.
