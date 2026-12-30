#!/bin/sh
# Records scenes and prints how the mix stands: sh tools/audio/mix/mix.sh <godot> [market rain chase run reading]
# About 50 seconds, all scenes side by side. Needs NumPy and SciPy.
here=$(cd "$(dirname "$0")" && pwd)
godot=$1
shift
out=$(mktemp -d)
for s in ${@:-market rain chase run reading}; do
	"$godot" --headless --path "$here/../../../game" -s "$here/record.gd" -- "$s" "$out/$s" 40 >"$out/$s.log" 2>&1 &
done
wait
for s in ${@:-market rain chase run reading}; do
	grep -h "SCRIPT ERROR" "$out/$s.log"
	python3 "$here/report.py" "$out/$s"
done
rm -r "$out"
