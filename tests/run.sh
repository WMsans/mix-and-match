#!/usr/bin/env bash
# The whole test suite, one Godot per test file, a few at a time. Arguments: only those test files.
# --fixed-fps runs game time as fast as the machine can: every frame is still one 1/60 s physics tick.
# Each file gets its own user:// so parallel files can't touch each other's fixtures.
# Prints the failures, then ALL TESTS PASSED or FAILED; full logs stay in the printed folder on failure.
cd "$(dirname "$0")/.." || exit 1
logs=$(mktemp -d)
files=("$@"); [ ${#files[@]} -eq 0 ] && files=($(cd tests && ls test_*.gd))
jobs=${JOBS:-$(( $(nproc) / 2 > 8 ? 8 : ($(nproc) + 1) / 2 ))}
export logs
printf '%s\n' "${files[@]}" | xargs -P "$jobs" -I{} bash -c '
	mkdir -p "$logs/{}.data"
	XDG_DATA_HOME="$logs/{}.data" timeout 600 godot --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd -- {} > "$logs/{}.log" 2>&1
	grep -q "^ALL TESTS PASSED" "$logs/{}.log" || echo {} >> "$logs/failed"'
grep -h "^TIME" "$logs"/*.log | sort -k2 -rn | head -5
if [ -s "$logs/failed" ]; then
	while read -r f; do echo "== $f"; grep -h "FAILED\|expected\|SCRIPT ERROR\|Parse Error" "$logs/$f.log" || tail -5 "$logs/$f.log"; done < "$logs/failed"
	echo "FAILED (logs: $logs)"; exit 1
fi
rm -rf "$logs"
echo "ALL TESTS PASSED"
