#!/bin/sh
# Build, check and render one version. The checks run side by side, then the three views: at most 3 Blenders at once.
# Run: sh build.sh <make_script.py> <folder>/run_v6.blend [--force]
# Set BLENDER if Blender is not in the default place.
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
H=$(cd "$(dirname "$0")" && pwd); MAKE=$1; OUT=$2; LOG="${OUT%.blend}.log"
if grep -q run_cycle "$MAKE"; then CHECK=check_loop.py; else CHECK=check_idle.py; fi

mkdir -p "$(dirname "$OUT")"
"$B" --background --factory-startup "$H/../assets/rig_working.blend" --python-exit-code 1 --python "$MAKE" -- "$OUT" $3 > "$LOG" 2>&1 \
  && [ -f "$OUT" ] && ! grep -q "exists: use the next" "$LOG" || { grep -E "Error|exists" "$LOG"; rm -f "$LOG"; echo "BUILD FAILED"; exit 1; }
"$B" --background --factory-startup "$OUT" --python-exit-code 1 --python "$H/$CHECK" > "$LOG" 2>&1 & c=$!
"$B" --background --factory-startup "$OUT" --python-exit-code 1 --python "$H/check_style.py" > "$LOG.style" 2>&1 & t=$!
s=""
if grep -qE "\[[\"']sword[\"']\]" "$MAKE"; then
  "$B" --background --factory-startup "$OUT" --python-exit-code 1 --python "$H/check_sword.py" > "$LOG.sword" 2>&1 & s=$!
fi
wait $c; cr=$?; wait $t; tr=$?; sr=0; [ -n "$s" ] && { wait $s; sr=$?; }
p=""
for v in front side game; do
  "$B" --background --factory-startup "$OUT" --python-exit-code 1 --python "$H/render.py" -- $v > /dev/null 2>&1 & p="$p $!"
done
bad=0
for i in $p; do wait $i || { echo "RENDER FAILED"; bad=1; }; done
[ $cr -eq 0 ] || { echo "CHECK FAILED"; bad=1; }
grep -E "^[A-Z-]+ |Error" "$LOG"; rm -f "$LOG"
[ $tr -eq 0 ] || { echo "STYLE CHECK FAILED"; bad=1; }
grep -E "^(FAIL|WARN|STYLE) |Error" "$LOG.style"; rm -f "$LOG.style"
if [ -n "$s" ]; then
  [ $sr -eq 0 ] || { echo "SWORD CHECK FAILED"; bad=1; }
  grep -E "^SWORD |Error" "$LOG.sword"; rm -f "$LOG.sword"
fi
python "$H/contact_sheet.py" "$OUT" || bad=1
exit $bad
