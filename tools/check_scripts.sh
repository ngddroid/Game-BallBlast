#!/usr/bin/env bash
# Parse/compile-checks every GDScript file (autoload names are reported as unknown in
# --check-only mode, so those lines are filtered out). Exit code 1 if anything is wrong.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/Godot.app/Contents/MacOS/Godot}"
bad=0
cd "$ROOT/game"
for f in $(find . -name "*.gd" -not -path "./.godot/*" | sed 's|^\./||'); do
  out=$("$GODOT" --headless --path "$ROOT/game" --check-only --script "res://$f" 2>&1 | grep -E "Parse Error|Compile Error" -A1 | grep -v -E "Failed to compile depended|Identifier not found: (Save|Game|Bridge|Audio)\b|^--" | grep -A1 -E "Error" | head -2)
  if [ -n "$out" ]; then echo "== $f"; echo "$out"; bad=1; fi
done
exit $bad
