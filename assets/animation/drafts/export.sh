# bash export.sh <drafts folder>: FBX and rbxmx of every draft, each verified. Publishes nothing.
# Only the rbxmx has the sword's turn in the fist. The markers are SlashStart, FootDown and SlashEnd.
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
H="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; S="$H/../../../.claude/skills/blender-animation/scripts"
O="$(cd "$1" && { pwd -W 2>/dev/null || pwd; })"; E="$O/export"; mkdir -p "$E"
bl() { "$B" -b --factory-startup "$1" --python-exit-code 1 --python "$S/$2" -- "${@:3}" >"$E/$n.$2.log" 2>&1 || echo "$n: $2 FAILED"; }
declare -A M=(
  [attack1_B]="7=SlashStart 9=FootDown 11=SlashEnd" [attack2_B]="7=SlashStart 8=FootDown 11=SlashEnd"
  [attack3_B]="7=SlashStart 7=FootDown 12=SlashEnd" [attack4_B]="9=SlashStart 11=FootDown 13=SlashEnd"
  [attack1_A]="11=SlashStart 13=FootDown 15=SlashEnd" [attack2_A]="11=SlashStart 12=FootDown 15=SlashEnd"
  [attack3_A]="11=SlashStart 11=FootDown 16=SlashEnd" [attack4_A]="15=SlashStart 17=FootDown 19=SlashEnd")
for n in attack{1,2,3,4}_{B,A} guard_hold guard_raise parry block_hit flinch_front flinch_left flinch_right stagger parried; do
  rm -f "$O/${n}_roblox.fbx"
  { bl "$O/$n.blend" export_fbx.py && bl "$O/$n.blend" verify_fbx.py && mv "$O/${n}_roblox.fbx" "$E/"
    bl "$O/$n.blend" export_rbxmx.py "$E/$n.rbxmx" ${M[$n]} && bl "$O/$n.blend" verify_rbxmx.py "$E/$n.rbxmx"; } &
done; wait
ls "$E" | grep -v log
