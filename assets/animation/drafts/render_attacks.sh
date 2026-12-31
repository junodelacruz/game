# bash render_attacks.sh <drafts folder> <folder with the current combo*_v1.blend>: frames, then side-by-side previews
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
H="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; S="$H/../../../.claude/skills/blender-animation/scripts"
O="$(cd "$1" && { pwd -W 2>/dev/null || pwd; })"; C="$(cd "$2" && { pwd -W 2>/dev/null || pwd; })"; F="$O/frames"; P="$O/previews"; mkdir -p "$F" "$P"
bl() { "$B" -b --factory-startup "$1" --python-exit-code 1 --python "$H/render_frames.py" -- "$S" "$F/$2" 2>&1 | grep -E "Error|  File"; }
for i in 1 2 3 4; do bl "$C/combo${i}_v1.blend" now$i & bl "$O/attack${i}_B.blend" B$i & bl "$O/attack${i}_A.blend" A$i & wait; done
for i in 1 2 3 4; do python "$H/sheets.py" "$P/attack$i" "current=$F/now$i" "B drop-in=$F/B$i" "A weighty=$F/A$i"; done
chain() { echo "$F/${1}1,$F/${1}2,$F/${1}3,$F/${1}4"; }
python "$H/sheets.py" "$P/combo_chain" "current=$(chain now)@16,16,17" "B drop-in=$(chain B)@16,16,17" "A weighty=$(chain A)@20,20,21"
