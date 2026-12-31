# bash build_attacks.sh <out folder>: builds and style-checks combo attacks 1 to 4, variants A and B
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
H="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"
K="$H/../../../.claude/skills/blender-animation"; S="$K/scripts"; mkdir -p "$1"; O="$(cd "$1" && { pwd -W 2>/dev/null || pwd; })"
bl() { "$B" -b --factory-startup "$1" --python-exit-code 1 --python "$2" -- "${@:3}" 2>&1; }
for v in A B; do
  for i in 1 2 3 4; do bl "$K/assets/rig_working.blend" "$H/make_attack_v2.py" "$S" "$O/attack${i}_$v.blend" $i $v --force | grep -E "^NOTE|Error|exists|  File" | sed "s/^/$v$i: /" & done; wait
  for i in 1 2 3 4; do bl "$O/attack${i}_$v.blend" "$S/check_style.py" | grep -E "^(FAIL|STYLE)|Error" | sed "s/^/$v$i: /" & done; wait
done
