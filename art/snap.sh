#!/bin/sh
# Render jobs with the Blobfall studio. Usage: art/snap.sh job[:filter] ...   (log in art/out/snap.log)
cd "$(dirname "$0")/.." || exit 1
GODOT=${GODOT:-.tools/Godot.app/Contents/MacOS/Godot}
mkdir -p art/out
perl -e 'alarm 900; exec @ARGV' "$GODOT" --path art/project --resolution 256x256 --disable-vsync --script res://snap.gd -- "$PWD/art/out" "$@" > art/out/snap.log 2>&1
code=$?
grep -E "SNAPPED|SCRIPT ERROR|Parse Error|ERROR" art/out/snap.log | head -20
exit $code
