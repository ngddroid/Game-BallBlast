#!/usr/bin/env python3
"""Merges validator shards into game/levels/level_table.bin plus a report and chart.

  python3 tools/merge_validation.py <out_dir> <table.bin>
"""
import csv
import glob
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

MAX = 10000
WAVE = [-0.030, -0.015, 0.0, 0.010, -0.005, 0.015, 0.025, 0.010, 0.035, 0.080]
STARTER = [0.02, 0.03, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.10, 0.12]


def design_d(level):
    if level <= 10:
        return STARTER[level - 1]
    r = math.ceil(level / 10)
    b = 0.15 + 0.82 * (1 - math.exp(-(r - 2) / 300)) ** 0.8
    return b + WAVE[(level - 1) % 10] * (0.6 + 0.4 * b)


def main():
    out_dir, table_path = sys.argv[1], sys.argv[2]
    rows = {}
    for path in sorted(glob.glob(os.path.join(out_dir, "shards", "*.csv"))):
        with open(path) as f:
            for row in csv.DictReader(f):
                rows[int(row["level"])] = row
    table = bytearray(MAX + 1)
    if os.path.exists(table_path):
        old = open(table_path, "rb").read()
        if len(old) == MAX + 1:
            table = bytearray(old)
    for lvl, row in rows.items():
        table[lvl] = min(255, int(row["attempt"]))
    with open(table_path, "wb") as f:
        f.write(bytes(table))

    merged = os.path.join(out_dir, "validation.csv")
    keys = list(next(iter(rows.values())).keys()) if rows else []
    with open(merged, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=keys)
        w.writeheader()
        for lvl in sorted(rows):
            w.writerow(rows[lvl])

    levels = sorted(rows)
    fails = [l for l in levels if rows[l]["pass"] != "1"]
    sigs = {}
    for l in levels:
        sigs.setdefault(rows[l]["sig"], []).append(l)
    dups = [v for v in sigs.values() if len(v) > 1]
    rerolled = sum(1 for l in levels if int(rows[l]["attempt"]) > 0)
    rows_ok = all(
        sum(design_d(l) for l in range(10 * r + 1, 10 * r + 11)) / 10
        > sum(design_d(l) for l in range(10 * (r - 1) + 1, 10 * r + 1)) / 10
        for r in range(1, MAX // 10)
    )

    # per-block statistics
    blocks = []
    size = 500
    for start in range(11, MAX + 1, size):
        ls = [l for l in levels if start <= l < start + size]
        if not ls:
            continue
        def avg(key):
            return sum(float(rows[l][key]) for l in ls) / len(ls)
        blocks.append({
            "range": f"{start}-{min(start + size - 1, MAX)}",
            "d": sum(design_d(l) for l in ls) / len(ls),
            "std_win": sum(int(rows[l]["wins"]) / max(1, int(rows[l]["runs"])) for l in ls) / len(ls),
            "hits": avg("avg_hits"),
            "novice_win": avg("novice_win"),
            "novice_prog": avg("novice_prog"),
            "time": avg("avg_t"),
        })

    lines = [
        "# Level validation report",
        "",
        f"- Levels validated: **{len(levels)}** (11–{max(levels) if levels else 0}); levels 1–10 are hand-made and checked separately (Novice bot, zero upgrades).",
        f"- Passed all checks: **{len(levels) - len(fails)}**; failed: **{len(fails)}**" + (f" → {fails[:40]}" if fails else ""),
        f"- Levels that needed a re-rolled seed: {rerolled}",
        f"- Similar compositions (same sizes/types/spawn kinds; positions, timing and HP still differ): {len(dups)} group(s)",
        "- Full layout uniqueness (`game/tools/uniq.gd`): run separately; 22 Nov 2026 result: 10,000 unique, 0 duplicates",
        f"- Design difficulty: every row of 10 harder on average than the row before: **{'yes' if rows_ok else 'NO'}** (all 1,000 rows)",
        "",
        "| Levels | Design D | Standard bot win % | Hits per run | Novice win % | Novice progress | Avg clear (s) |",
        "|---|---|---|---|---|---|---|",
    ]
    for b in blocks:
        lines.append(f"| {b['range']} | {b['d']:.2f} | {b['std_win']*100:.0f}% | {b['hits']:.2f} | {b['novice_win']*100:.0f}% | {b['novice_prog']*100:.0f}% | {b['time']:.0f} |")
    report = os.path.join(out_dir, "report.md")
    with open(report, "w") as f:
        f.write("\n".join(lines) + "\n")

    # chart: design D and novice progress per 100-level window
    W, H, P = 1400, 600, 70
    img = Image.new("RGB", (W, H), (26, 15, 60))
    d = ImageDraw.Draw(img)
    for i in range(5):
        y = P + (H - 2 * P) * i / 4
        d.line([(P, y), (W - P, y)], fill=(60, 45, 110))
    def pts(fn, lo, hi):
        out = []
        for k in range(0, MAX, 100):
            ls = [l for l in range(max(11, k + 1), k + 101) if l in rows] or [k + 1]
            v = fn(ls)
            x = P + (W - 2 * P) * k / MAX
            y = H - P - (H - 2 * P) * (v - lo) / (hi - lo)
            out.append((x, y))
        return out
    d.line(pts(lambda ls: sum(design_d(l) for l in ls) / len(ls), 0, 1.1), fill=(255, 63, 164), width=4)
    d.line(pts(lambda ls: 1 - sum(float(rows[l]["novice_prog"]) for l in ls if l in rows) / max(1, len([l for l in ls if l in rows])), 0, 1.1), fill=(63, 224, 255), width=3)
    try:
        font = ImageFont.truetype(os.path.join(os.path.dirname(__file__), "..", "game", "assets", "fonts", "LilitaOne-Regular.ttf"), 26)
    except Exception:
        font = None
    d.text((P, 18), "Blobfall difficulty: design D (pink) and Novice-bot struggle = 1 - progress (cyan), per 100 levels", fill="white", font=font)
    d.text((P, H - 45), "level 1", fill=(200, 190, 240), font=font)
    d.text((W - P - 120, H - 45), "level 10,000", fill=(200, 190, 240), font=font)
    img.save(os.path.join(out_dir, "difficulty_chart.png"))
    print(open(report).read())


if __name__ == "__main__":
    main()
