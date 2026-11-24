#!/usr/bin/env python3
"""Backdrops (1400×2400, soft-focus) import as lossy WebP without mipmaps: tiny in the APK and
a third less memory. Returns exit code 3 when any .import file changed (re-import needed)."""
import glob
import os
import re
import sys

root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "backdrops")
changed = 0
for f in glob.glob(os.path.join(root, "*.webp.import")):
    t = open(f).read()
    n = re.sub(r"compress/mode=\d", "compress/mode=1", t)
    n = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=0.85", n)
    n = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=false", n)
    if n != t:
        open(f, "w").write(n)
        changed += 1
sys.exit(3 if changed else 0)
