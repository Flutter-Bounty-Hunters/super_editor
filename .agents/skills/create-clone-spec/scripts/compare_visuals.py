#!/usr/bin/env python3
"""Zero-dependency visual diff & fidelity scorer for clone_spec painted specs and live clones.

Uses ffmpeg/ffprobe so it runs on any macOS/Linux host without Pillow/PIL or NumPy.

Usage:
  compare_visuals.py <candidate_image> <reference_image> [--grid 4x3] [--diff-out diff.png] [--allow-resize]
"""

from __future__ import annotations

import argparse
import os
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


def load_rgb(path: str, target_dims: tuple[int, int] | None = None) -> tuple[int, int, bytes]:
    w, h = get_dims(path)
    cmd = ["ffmpeg", "-v", "error", "-i", path]
    if target_dims is not None and (w, h) != target_dims:
        tw, th = target_dims
        cmd += ["-vf", f"scale={tw}:{th}:flags=lanczos"]
        w, h = tw, th
    cmd += ["-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    raw = subprocess.check_output(cmd)
    return w, h, raw


def write_rgb_png(path: str, w: int, h: int, raw: bytes) -> None:
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    proc = subprocess.run(
        [
            "ffmpeg",
            "-y",
            "-v",
            "error",
            "-f",
            "rawvideo",
            "-pix_fmt",
            "rgb24",
            "-s",
            f"{w}x{h}",
            "-i",
            "-",
            path,
        ],
        input=raw,
        check=True,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"ffmpeg failed writing {path}")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Compare a painted spec or live clone render against a reference image."
    )
    parser.add_argument("candidate", help="Path to candidate PNG/JPG (painted spec or live clone render)")
    parser.add_argument("reference", help="Path to reference PNG/JPG (painted spec or real target screenshot)")
    parser.add_argument(
        "--grid",
        default="",
        help="Optional CxR grid (e.g. 4x3) to report top highest-error screen regions",
    )
    parser.add_argument(
        "--diff-out",
        default="",
        help="Optional output PNG path for an amplified RGB diff heatmap",
    )
    parser.add_argument(
        "--diff-gain",
        type=float,
        default=4.0,
        help="Amplification factor for --diff-out heatmap (default: 4.0)",
    )
    parser.add_argument(
        "--allow-resize",
        action="store_true",
        help="Resize candidate to reference dimensions if sizes differ (disabled by default to catch scale bugs)",
    )
    args = parser.parse_args()

    cw, ch = get_dims(args.candidate)
    rw, rh = get_dims(args.reference)
    if (cw, ch) != (rw, rh):
        if not args.allow_resize:
            print(
                f"ERROR: Dimension mismatch: candidate is {cw}x{ch}, reference is {rw}x{rh}. "
                "Render at 1:1 reference dimensions or pass --allow-resize.",
                file=sys.stderr,
            )
            return 2
        print(f"WARN: Resizing candidate {cw}x{ch} -> {rw}x{rh} for comparison")

    w, h, cand = load_rgb(args.candidate, (rw, rh) if args.allow_resize else None)
    _, _, ref = load_rgb(args.reference)

    n_pixels = w * h
    if len(cand) != n_pixels * 3 or len(ref) != n_pixels * 3:
        print("ERROR: Unexpected raw RGB buffer size", file=sys.stderr)
        return 1

    grid_cols, grid_rows = 0, 0
    if args.grid:
        parts = args.grid.lower().split("x")
        if len(parts) != 2:
            print(f"ERROR: Invalid --grid '{args.grid}'; expected CxR like 4x3", file=sys.stderr)
            return 2
        grid_cols, grid_rows = int(parts[0]), int(parts[1])
        cell_sum = [0] * (grid_cols * grid_rows)
        cell_cnt = [0] * (grid_cols * grid_rows)
    else:
        cell_sum = []
        cell_cnt = []

    diff_buf = bytearray(len(cand)) if args.diff_out else None
    gain = args.diff_gain

    total_abs = 0
    exact = 0
    within_10 = 0
    within_25 = 0

    for idx in range(n_pixels):
        o = idx * 3
        dr = abs(cand[o] - ref[o])
        dg = abs(cand[o + 1] - ref[o + 1])
        db = abs(cand[o + 2] - ref[o + 2])
        s = dr + dg + db
        total_abs += s
        m = dr if dr >= dg else dg
        if db > m:
            m = db
        if m == 0:
            exact += 1
            within_10 += 1
            within_25 += 1
        elif m <= 10:
            within_10 += 1
            within_25 += 1
        elif m <= 25:
            within_25 += 1

        if grid_cols > 0:
            y = idx // w
            x = idx - y * w
            gx = min(grid_cols - 1, (x * grid_cols) // w)
            gy = min(grid_rows - 1, (y * grid_rows) // h)
            gi = gy * grid_cols + gx
            cell_sum[gi] += s
            cell_cnt[gi] += 3

        if diff_buf is not None:
            # Show amplified red/magenta highlight where pixels differ, dimmed reference elsewhere
            if m == 0:
                diff_buf[o] = ref[o] // 4
                diff_buf[o + 1] = ref[o + 1] // 4
                diff_buf[o + 2] = ref[o + 2] // 4
            else:
                diff_buf[o] = min(255, int(m * gain))
                diff_buf[o + 1] = min(255, int((dr + dg + db) * gain / 6.0))
                diff_buf[o + 2] = min(255, int(db * gain))

    mae = total_abs / (n_pixels * 3)
    print(f"Dimensions: {w}x{h} ({n_pixels:,} pixels)")
    print(f"MAE:        {mae:.3f} / 255")
    print(f"Exact:      {100.0 * exact / n_pixels:.2f}%")
    print(f"Within ±10: {100.0 * within_10 / n_pixels:.2f}%")
    print(f"Within ±25: {100.0 * within_25 / n_pixels:.2f}%")

    if grid_cols > 0:
        ranked = []
        for gy in range(grid_rows):
            for gx in range(grid_cols):
                gi = gy * grid_cols + gx
                c_mae = cell_sum[gi] / max(1, cell_cnt[gi])
                x0 = (gx * w) // grid_cols
                x1 = ((gx + 1) * w) // grid_cols
                y0 = (gy * h) // grid_rows
                y1 = ((gy + 1) * h) // grid_rows
                ranked.append((c_mae, gx, gy, x0, y0, x1, y1))
        ranked.sort(reverse=True)
        print(f"Top error regions ({grid_cols}x{grid_rows} grid):")
        for c_mae, gx, gy, x0, y0, x1, y1 in ranked[:5]:
            print(f"  cell({gx},{gy}) [{x0},{y0}..{x1},{y1}] -> MAE {c_mae:.2f}")

    if diff_buf is not None:
        write_rgb_png(args.diff_out, w, h, bytes(diff_buf))
        print(f"Diff heatmap written to: {args.diff_out}")

    return 0


if __name__ == "__main__":
    sys.exit(main())
