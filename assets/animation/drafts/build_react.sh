# bash build_react.sh <out folder> [clip ...]: builds and style-checks the guard, parry and reaction clips
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
H="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; K="$H/../../../.claude/skills/blender-animation"; S="$K/scripts"
mkdir -p "$1"; O="$(cd "$1" && { pwd -W 2>/dev/null || pwd; })"; shift
C=${*:-guard_hold guard_raise parry block_hit flinch_front flinch_left flinch_right stagger parried}
bl() { "$B" -b --factory-startup "$1" --python-exit-code 1 --python "$2" -- "${@:3}" 2>&1; }
for n in $C; do { bl "$K/assets/rig_working.blend" "$H/make_react_v1.py" "$S" "$O/$n.blend" $n | grep -E "^NOTE|Error|  File"
  bl "$O/$n.blend" "$S/check_style.py" | grep -E "^(FAIL|STYLE)|Error"; } | sed "s/^/$n: /" > "$O/$n.check.txt" & done; wait
for n in $C; do cat "$O/$n.check.txt"; done
