#!/bin/bash
# Build a clip that moves only some bones (a draw, a sheathe), then check it alone and over real body animations.
# Run: bash build_clip.sh <make_script.py> <folder>/draw_v1.blend <idle.blend> <idle to.blend> <run.blend> <run to.blend> [--force] [--no-render]
# The runs are checked at four points of the stride. Results and .blends go to <folder>/layers/.
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
H=$(cd "$(dirname "$0")" && pwd)
MAKE=$1; OUT=$2; IA=$3; IB=$4; RA=$5; RB=$6; shift 6
FORCE=""; RENDER=1
for a in "$@"; do case $a in --force) FORCE=--force;; --no-render) RENDER="";; esac; done
L="$(dirname "$OUT")/layers"; V=$(basename "${OUT%.blend}"); mkdir -p "$L"
blend() { "$B" --background --factory-startup "$1" --python-exit-code 1 --python "$2" -- "${@:3}"; }

blend "$H/../assets/rig_working.blend" "$MAKE" "$OUT" $FORCE > "$L/$V.log" 2>&1 || { grep -E "Error|exists" "$L/$V.log"; echo "BUILD FAILED"; exit 1; }
one() {   # name, then layer_clip.py's arguments
  n=$1; shift; f="$L/${V}_$n.blend"
  blend "$OUT" "$H/layer_clip.py" "$f" "$@" > "$L/${V}_$n.log" 2>&1 || { echo "$n: LAYER FAILED"; grep Error "$L/${V}_$n.log"; return 1; }
  blend "$f" "$H/check_style.py" > "$L/${V}_$n.log" 2>&1; r=$?
  grep -E "^(FAIL|WARN|BODY|ACCEPTED|STYLE) |Error" "$L/${V}_$n.log" | sed "s/^/$n: /"
  return $r
}
blend "$OUT" "$H/check_style.py" > "$L/${V}_alone.log" 2>&1 & p="$!"
one idle "$IA" "$IB" & p="$p $!"
for s in 0 25; do one run$s "$RA" "$RB" .$s 1.5625 & p="$p $!"; done
bad=0; for i in $p; do wait $i || bad=1; done     # at most 4 Blenders at once
p=""
for s in 50 75; do one run$s "$RA" "$RB" .$s 1.5625 & p="$p $!"; done
for i in $p; do wait $i || bad=1; done
grep -E "^(FAIL|WARN|STYLE) |Error" "$L/${V}_alone.log" | sed "s/^/alone: /"
if [ -n "$RENDER" ]; then
  p=""
  # One process per file, all three views in it: one per view made twelve fight over the GPU and took ten times as long
  for n in idle run0; do "$B" --background --factory-startup "$L/${V}_$n.blend" --python-exit-code 1 --python "$H/render.py" > /dev/null 2>&1 & p="$p $!"; done
  for i in $p; do wait $i || { echo "RENDER FAILED"; bad=1; }; done
  for n in idle run0; do python "$H/contact_sheet.py" "$L/${V}_$n.blend" || bad=1; done
fi
exit $bad
