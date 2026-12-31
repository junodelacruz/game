# bash render_react.sh <drafts folder>: frames and previews of the guard, parry and reaction clips
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
H="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; S="$H/../../../.claude/skills/blender-animation/scripts"
O="$(cd "$1" && { pwd -W 2>/dev/null || pwd; })"; F="$O/frames"; P="$O/previews"; mkdir -p "$F" "$P"
for n in guard_hold guard_raise parry block_hit flinch_front flinch_left flinch_right stagger parried; do
  "$B" -b --factory-startup "$O/$n.blend" --python-exit-code 1 --python "$H/render_frames.py" -- "$S" "$F/$n" 2>&1 | grep -E "Error|  File" &
done; wait
python "$H/sheets.py" "$P/guard_and_parry" "guard raise=$F/guard_raise" "parry=$F/parry" "block hit=$F/block_hit" "guard hold\n(loops)=$F/guard_hold"
python "$H/sheets.py" "$P/hit_reactions" "hit from front=$F/flinch_front" "hit from its left=$F/flinch_left" "hit from its right=$F/flinch_right" "heavy stagger=$F/stagger" "parried\n(attacker)=$F/parried"
