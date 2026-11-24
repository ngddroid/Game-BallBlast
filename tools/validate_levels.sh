#!/usr/bin/env bash
# Validates all 10,000 levels on every CPU core, then writes game/levels/level_table.bin
# (validated seed attempt per level) and the report in game/tools/out/.
#   tools/validate_levels.sh            # all levels 11..10000
#   tools/validate_levels.sh 11 2000    # a range (table entries outside it are kept)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/Godot.app/Contents/MacOS/Godot}"
FROM="${1:-11}"
TO="${2:-10000}"
JOBS="${JOBS:-$(sysctl -n hw.ncpu)}"
OUT="$ROOT/tools/out"
mkdir -p "$OUT/shards"
rm -f "$OUT"/shards/*.csv
"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
TOTAL=$((TO - FROM + 1))
# Interleave levels so every shard gets a similar mix of easy and hard levels.
CHUNK=$(( (TOTAL + JOBS * 4 - 1) / (JOBS * 4) ))
pids=()
i=0
start=$FROM
while [ "$start" -le "$TO" ]; do
  end=$((start + CHUNK - 1)); [ "$end" -gt "$TO" ] && end=$TO
  "$GODOT" --headless --path "$ROOT/game" --script res://tools/validate.gd -- "$start" "$end" "$OUT/shards/s_$(printf %05d "$start").csv" >"$OUT/shards/s_$start.log" 2>&1 &
  pids+=($!)
  i=$((i + 1))
  if [ "${#pids[@]}" -ge "$JOBS" ]; then
    wait "${pids[0]}"; pids=("${pids[@]:1}")
  fi
  start=$((end + 1))
done
for p in "${pids[@]}"; do wait "$p"; done
python3 "$ROOT/tools/merge_validation.py" "$OUT" "$ROOT/game/levels/level_table.bin"
