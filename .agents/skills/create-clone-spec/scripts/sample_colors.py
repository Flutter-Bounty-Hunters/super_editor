#!/usr/bin/env python3
"""Zero-dependency RGB pixel sampler for clone_spec screenshots.

Uses ffmpeg/ffprobe so it runs on any macOS/Linux host without Pillow/PIL.

Usage:
  sample_colors.py info  <image>
  sample_colors.py box   <image> <x0> <y0> <x1> <y1> [--top N] [--step S]
  sample_colors.py scanx <image> <y> <x0> <x1>
  sample_colors.py scany <image> <x> <y0> <y1>
"""

import argparse
from collections import Counter
import subprocess
import sys


def get_dims(path: str) -> tuple[int, int]:
    out = subprocess.check_output(
        [
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "v:0",
            "-show_entries",
            "stream=width,height",
            "-of",
            "csv=p=0",
            path,
        ]
    ).decode().strip()
    w, h = map(int, out.split(","))
    return w, h


def load_rgb(path: str) -> tuple[int, int, bytes]:
    w, h = get_dims(path)
    raw = subprocess.check_output(
        ["ffmpeg", "-v", "error", "-i", path, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    )
    return w, h, raw


def clamp(v: int, lo: int, hi: int) -> int:
    return max(lo, min(hi, v))


def rgb_at(w: int, raw: bytes, x: int, y: int) -> tuple[int, int, int]:
    i = (y * w + x) * 3
    return raw[i], raw[i + 1], raw[i + 2]


def to_hex(rgb: tuple[int, int, int]) -> str:
    return f"#{rgb[0]:02X}{rgb[1]:02X}{rgb[2]:02X}"


def main() -> int:
    parser = argparse.ArgumentParser(description="Sample exact RGB hex colors from a screenshot.")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_info = sub.add_parser("info", help="Print image dimensions")
    p_info.add_argument("image")

    p_box = sub.add_parser("box", help="Print dominant hex colors inside a pixel rectangle")
    p_box.add_argument("image")
    p_box.add_argument("x0", type=int)
    p_box.add_argument("y0", type=int)
    p_box.add_argument("x1", type=int)
    p_box.add_argument("y1", type=int)
    p_box.add_argument("--top", type=int, default=8)
    p_box.add_argument("--step", type=int, default=1)

    p_scanx = sub.add_parser("scanx", help="Print hex values along a horizontal line")
    p_scanx.add_argument("image")
    p_scanx.add_argument("y", type=int)
    p_scanx.add_argument("x0", type=int)
    p_scanx.add_argument("x1", type=int)

    p_scany = sub.add_parser("scany", help="Print hex values along a vertical line")
    p_scany.add_argument("image")
    p_scany.add_argument("x", type=int)
    p_scany.add_argument("y0", type=int)
    p_scany.add_argument("y1", type=int)

    args = parser.parse_args()

    if args.cmd == "info":
        w, h = get_dims(args.image)
        print(f"{w}x{h}")
        return 0

    w, h, raw = load_rgb(args.image)

    if args.cmd == "box":
        x0, x1 = clamp(args.x0, 0, w - 1), clamp(args.x1, 0, w)
        y0, y1 = clamp(args.y0, 0, h - 1), clamp(args.y1, 0, h)
        counts: Counter[tuple[int, int, int]] = Counter()
        for y in range(y0, y1, max(1, args.step)):
            for x in range(x0, x1, max(1, args.step)):
                counts[rgb_at(w, raw, x, y)] += 1
        total = sum(counts.values()) or 1
        print(f"Image: {w}x{h} | Box: ({x0},{y0})-({x1},{y1}) | Samples: {total}")
        for rgb, n in counts.most_common(args.top):
            print(f"  {to_hex(rgb)}  {n:6d} ({100.0 * n / total:5.1f}%)")
        return 0

    if args.cmd == "scanx":
        y = clamp(args.y, 0, h - 1)
        for x in range(clamp(args.x0, 0, w - 1), clamp(args.x1, 0, w)):
            print(f"x={x:4d} y={y:4d}  {to_hex(rgb_at(w, raw, x, y))}")
        return 0

    if args.cmd == "scany":
        x = clamp(args.x, 0, w - 1)
        for y in range(clamp(args.y0, 0, h - 1), clamp(args.y1, 0, h)):
            print(f"x={x:4d} y={y:4d}  {to_hex(rgb_at(w, raw, x, y))}")
        return 0

    return 1


if __name__ == "__main__":
    sys.exit(main())
