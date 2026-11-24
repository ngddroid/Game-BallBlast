#!/usr/bin/env bash
# Imports the Godot project headlessly, exports it as a zip, and unpacks it into the
# directory given as $1 (Gradle adds it to the APK assets; Godot reads res:// from there).
# Prints only errors/warnings plus the final size. Full log: game/export/build.log
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/Godot.app/Contents/MacOS/Godot}"
OUT_DIR="${1:-$ROOT/app/build/generated/godot/assets}"
ZIP="$ROOT/game/export/game.zip"
LOG="$ROOT/game/export/build.log"
mkdir -p "$ROOT/game/export" "$OUT_DIR"
: > "$LOG"
"$GODOT" --headless --path "$ROOT/game" --import >>"$LOG" 2>&1 || { cat "$LOG"; exit 1; }
# backdrops: lossy WebP, no mipmaps (re-import only when settings changed)
if ! python3 "$ROOT/tools/fix_backdrop_imports.py"; then
  "$GODOT" --headless --path "$ROOT/game" --import >>"$LOG" 2>&1 || { cat "$LOG"; exit 1; }
fi
rm -f "$ZIP"
"$GODOT" --headless --path "$ROOT/game" --export-pack "Android" "$ZIP" >>"$LOG" 2>&1 || { cat "$LOG"; exit 1; }
[ -f "$ZIP" ] || { echo "Export failed, see $LOG"; sed -e 's/\x1b\[[0-9;]*m//g' "$LOG" | tail -n 40; exit 1; }
find "$OUT_DIR" -mindepth 1 -delete
unzip -q -o "$ZIP" -d "$OUT_DIR"
# Surface script/import problems (ignore the harmless adb-daemon probe).
sed -e 's/\x1b\[[0-9;]*m//g' "$LOG" | grep -E "ERROR|SCRIPT ERROR|Parse Error|WARNING" | grep -v -i "daemon" | sort -u | head -n 60 || true
echo "game data: $(du -sh "$ZIP" | cut -f1) zipped, $(du -sh "$OUT_DIR" | cut -f1) unpacked"
