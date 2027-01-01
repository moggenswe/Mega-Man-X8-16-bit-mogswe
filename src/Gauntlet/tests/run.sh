#!/bin/bash
# Runs the Rooster tests, two at a time, each with its own empty save folder.
# Usage: src/Gauntlet/tests/run.sh /path/to/Godot_v3.5.3 [case ...]
# Use the normal engine, not the headless one: with that the tests never finish.
# Without a display, xvfb-run is used. SHOTS=/folder also saves screenshots.
godot="$1"; shift
case "$godot" in *headless*) echo "Use the normal engine, not the headless one."; exit 1;; esac
cases="${*:-direct pad move knee kick special hurt desperation pause lose win}"
project="$(cd "$(dirname "$0")/../../.." && pwd)"
work="$(mktemp -d)"
display=""; [ -z "$DISPLAY" ] && display="xvfb-run -a"
run_case() {
	mkdir -p "$work/$1"
	scene=RoosterTest; [ "$1" = direct ] && scene=DirectStart
	HOME="$work/$1" XDG_DATA_HOME="$work/$1" timeout 110 $display "$godot" --path "$project" --fixed-fps 60 \
		--audio-driver Dummy --resolution "${RES:-796x448}" res://src/Gauntlet/tests/$scene.tscn --case="$1" > "$work/$1.log" 2>&1
	code=$?
	# The Godot editor stops the game on a script error, so that is a failure too.
	[ $code -eq 0 ] && grep -qa "SCRIPT ERROR" "$work/$1.log" && code=1
	{ grep -aE "^  (ok|FAIL)|^       |^(PASS|FAIL)" "$work/$1.log"
	  grep -aA1 "SCRIPT ERROR" "$work/$1.log" | grep -v "^--" | paste - - | tr -s ' ' | sort | uniq -c | head -20
	  [ $code -ne 0 ] && echo "FAIL $1 (exit $code, log: $work/$1.log)"; } > "$work/$1.out"
	cat "$work/$1.out"
	return $code
}
export -f run_case; export work display godot project
printf '%s\n' $cases | xargs -P "${JOBS:-2}" -I{} bash -c 'run_case {}'
