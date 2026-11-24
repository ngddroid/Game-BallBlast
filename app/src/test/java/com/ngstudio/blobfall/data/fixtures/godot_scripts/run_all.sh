#!/usr/bin/env bash
# Regenerates the Godot fixtures for the Kotlin data tests. NEVER runs on the real game/ folder:
# it copies game/ to a scratch folder, renames the project (so user:// is a separate folder) and
# runs the scripts there.  Usage: run_all.sh <scratch dir>
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../../../../../../../../.." && pwd)"
GODOT="${GODOT:-$ROOT/.tools/Godot.app/Contents/MacOS/Godot}"
S="${1:?scratch dir}"
FIX="$HERE/.."
U="$HOME/Library/Application Support/Godot/app_userdata/BlobfallPortScratch"
rm -rf "$S/gamecopy"
rsync -a --exclude ".godot" --exclude "export" --exclude "tools/out*" "$ROOT/game/" "$S/gamecopy/"
sed -i '' 's/^config\/name="Blobfall"/config\/name="BlobfallPortScratch"/' "$S/gamecopy/project.godot"
mkdir -p "$S/gamecopy/porttest"
cp "$HERE"/*.gd "$S/gamecopy/porttest/"
for n in dump_node make_save read_kotlin; do sed "s/dump_node.gd/$n.gd/" "$HERE/dump.tscn" > "$S/gamecopy/porttest/$n.tscn"; done
"$GODOT" --headless --path "$S/gamecopy" --import >/dev/null 2>&1 || true
rm -rf "$U"
"$GODOT" --headless --path "$S/gamecopy" res://porttest/dump_node.tscn -- "$FIX/godot_dump.json"
"$GODOT" --headless --path "$S/gamecopy" res://porttest/make_save.tscn -- "$FIX/godot_save_expect.json"
cp "$U/blobfall_save.json" "$FIX/godot_save.json"
cp "$U/blobfall_save.bak" "$FIX/godot_save.bak"
echo "Now run: ./gradlew :app:testDebugUnitTest --tests '*SaveFormatTest.kotlinScenario*'"
echo "then copy the printed KOTLIN_SAVE_FOR_GODOT/blobfall_save.json to \"$U/blobfall_save.json\" (delete the .bak), and run:"
echo "  \"$GODOT\" --headless --path \"$S/gamecopy\" res://porttest/read_kotlin.tscn -- \"$FIX/godot_read_kotlin.json\""
echo "  cp \"$U/blobfall_save.json\" \"$FIX/godot_after_kotlin.json\""
