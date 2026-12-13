#!/usr/bin/env python3
"""Verify a recorded clone demo MP4 (dimensions, codec, fps, seamless loop diff)
and extract keyframe PNGs (+ optional tiled contact sheet) for mandatory visual QA.

Uses Python 3 stdlib + ffprobe/ffmpeg only (zero third-party dependencies).
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Validate clone demo MP4 metrics, seamless loop parity, and extract QA PNGs."
    )
    parser.add_argument("mp4", help="Path to the recorded .mp4 file")
    parser.add_argument(
        "--out-dir",
        help="Scratch directory to write extracted keyframe PNGs (do not use /tmp or the repo)",
    )
    parser.add_argument(
        "--timestamps",
        nargs="*",
        type=float,
        help="Optional explicit timestamps (in seconds) to extract; defaults to 6 evenly spaced frames including start & end",
    )
    parser.add_argument(
        "--contact-sheet",
        action="store_true",
        help="Also generate a 4x3 (12-frame) tiled contact_sheet.png in --out-dir for dense visual QA",
    )
    parser.add_argument(
        "--expected-width",
        type=int,
        default=900,
        help="Expected canonical video width in pixels (default: 900; pass 0 to skip check)",
    )
    parser.add_argument(
        "--max-aspect-ratio",
        type=float,
        default=2.4,
        help="Maximum acceptable width/height aspect ratio (default: 2.4 to prevent wide/short strips; pass 0 to skip)",
    )
    parser.add_argument(
        "--min-aspect-ratio",
        type=float,
        default=0.85,
        help="Minimum acceptable width/height aspect ratio (default: 0.85; pass 0 to skip)",
    )
    parser.add_argument(
        "--max-loop-diff",
        type=float,
        default=0.5,
        help="Maximum acceptable mean RGB diff (0..255) between Frame 0 and final frame (default: 0.5)",
    )
    parser.add_argument(
        "--expected-theme",
        choices=("dark", "light"),
        help="Optional expected canvas theme polarity ('dark' or 'light') to catch accidental background flips across a library",
    )
    parser.add_argument(
        "--max-bottom-dead-frac",
        type=float,
        default=0.30,
        help="Maximum acceptable fraction of pure empty background at the bottom across the entire clip (default: 0.30; pass 0 to skip)",
    )
    return parser.parse_args()


def probe_video(mp4_path: str) -> dict:
    raw = subprocess.check_output(
        [
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "v:0",
            "-show_entries",
            "stream=codec_name,pix_fmt,width,height,r_frame_rate,nb_frames,duration",
            "-of",
            "json",
            mp4_path,
        ]
    )
    streams = json.loads(raw).get("streams", [])
    if not streams:
        raise RuntimeError(f"No video stream found in {mp4_path}")
    return streams[0]


def analyze_decoded_frames(
    mp4_path: str, width: int, height: int
) -> tuple[int, float, tuple[int, int, int], str, float]:
    """Decode all RGB frames once and compute:
    - total frame count
    - Frame 0 vs final frame mean RGB diff
    - detected canvas background RGB (from bottom-right corner of Frame 0)
    - theme polarity ('dark' or 'light')
    - unused bottom dead-space fraction across sampled frames
    """
    raw = subprocess.check_output(
        [
            "ffmpeg",
            "-v",
            "error",
            "-i",
            mp4_path,
            "-f",
            "rawvideo",
            "-pix_fmt",
            "rgb24",
            "pipe:1",
        ]
    )
    frame_size = width * height * 3
    if frame_size == 0 or len(raw) < frame_size:
        raise RuntimeError("Decoded video has 0 frames")
    n_frames = len(raw) // frame_size
    first = raw[:frame_size]
    last = raw[(n_frames - 1) * frame_size : n_frames * frame_size]
    mean_diff = sum(abs(a - b) for a, b in zip(first, last)) / frame_size

    # Sample background RGB from bottom-right interior pixel (inset by 4 px to avoid edge artifacts).
    sample_x = max(0, width - 5)
    sample_y = max(0, height - 5)
    bg_idx = (sample_y * width + sample_x) * 3
    bg_rgb = (first[bg_idx], first[bg_idx + 1], first[bg_idx + 2])
    luma = 0.2126 * bg_rgb[0] + 0.7152 * bg_rgb[1] + 0.0722 * bg_rgb[2]
    detected_theme = "dark" if luma < 128.0 else "light"

    # Scan up to 16 evenly spaced frames from bottom up to find the lowest row containing
    # non-background pixels (tolerance = 14 per channel to ignore H.264 compression noise).
    sample_count = min(n_frames, 16)
    sample_indices = (
        [0]
        if sample_count == 1
        else sorted({round(i * (n_frames - 1) / (sample_count - 1)) for i in range(sample_count)})
    )
    bg_r, bg_g, bg_b = bg_rgb
    row_stride = width * 3
    x_step = max(1, width // 180)
    max_content_y = 0

    for fi in sample_indices:
        base = fi * frame_size
        for y in range(height - 1, max_content_y, -1):
            row_start = base + y * row_stride
            found = False
            for x in range(0, width, x_step):
                px = row_start + x * 3
                if (
                    abs(raw[px] - bg_r) > 14
                    or abs(raw[px + 1] - bg_g) > 14
                    or abs(raw[px + 2] - bg_b) > 14
                ):
                    max_content_y = y
                    found = True
                    break
            if found:
                break

    bottom_dead_frac = max(0.0, (height - 1 - max_content_y) / height) if height > 0 else 0.0
    return n_frames, mean_diff, bg_rgb, detected_theme, bottom_dead_frac


def extract_frames(
    mp4_path: str,
    out_dir: str,
    duration: float,
    timestamps: list[float] | None,
    contact_sheet: bool,
) -> None:
    os.makedirs(out_dir, exist_ok=True)
    if timestamps:
        points = [(f"frame_{i+1:02d}_{t:.2f}s.png", t) for i, t in enumerate(timestamps)]
    else:
        end_t = max(0.0, duration - 0.1)
        points = [
            ("01_start.png", min(0.1, end_t)),
            ("02_beat1.png", duration * 0.22),
            ("03_beat2.png", duration * 0.44),
            ("04_beat3.png", duration * 0.66),
            ("05_beat4.png", duration * 0.84),
            ("06_end.png", end_t),
        ]

    for filename, t in points:
        subprocess.check_call(
            [
                "ffmpeg",
                "-y",
                "-v",
                "error",
                "-ss",
                f"{max(0.0, t):.3f}",
                "-i",
                mp4_path,
                "-frames:v",
                "1",
                os.path.join(out_dir, filename),
            ]
        )

    if contact_sheet:
        # 4x3 (12-frame) tiled overview with 360px tile width for denser visual QA
        fps_sample = max(0.1, 12.0 / max(duration, 0.5))
        subprocess.check_call(
            [
                "ffmpeg",
                "-y",
                "-v",
                "error",
                "-i",
                mp4_path,
                "-vf",
                f"fps={fps_sample:.4f},scale=360:-2:flags=lanczos,tile=4x3:padding=6:margin=6:color=0xE5E5E5",
                "-frames:v",
                "1",
                os.path.join(out_dir, "contact_sheet.png"),
            ]
        )


def main() -> int:
    args = parse_args()
    if not os.path.isfile(args.mp4):
        print(f"ERROR: File not found: {args.mp4}", file=sys.stderr)
        return 2

    info = probe_video(args.mp4)
    width = int(info["width"])
    height = int(info["height"])
    codec = info.get("codec_name", "")
    pix_fmt = info.get("pix_fmt", "")
    fps_str = info.get("r_frame_rate", "")
    duration = float(info.get("duration", 0.0))
    size_kb = os.path.getsize(args.mp4) / 1024.0
    aspect_ratio = width / height if height > 0 else 0.0

    n_frames, mean_diff, bg_rgb, detected_theme, bottom_dead_frac = analyze_decoded_frames(
        args.mp4, width, height
    )
    bg_hex = f"#{bg_rgb[0]:02X}{bg_rgb[1]:02X}{bg_rgb[2]:02X}"

    print(
        f"Video: {os.path.basename(args.mp4)} | {width}x{height} ({aspect_ratio:.2f}:1) | "
        f"{fps_str} fps | {codec}/{pix_fmt} | {duration:.2f}s ({n_frames} frames) | {size_kb:.1f} KB"
    )
    print(
        f"Loop check (Frame 0 vs Frame {n_frames - 1}): mean_diff = {mean_diff:.4f} | "
        f"Canvas: {bg_hex} ({detected_theme}) | Unused bottom band: {bottom_dead_frac * 100:.1f}%"
    )

    issues: list[str] = []
    if width % 2 != 0 or height % 2 != 0:
        issues.append(f"Dimensions must be even for yuv420p, got {width}x{height}")
    if args.expected_width > 0 and width != args.expected_width:
        issues.append(f"Expected width {args.expected_width}, got {width}")
    if args.max_aspect_ratio > 0 and aspect_ratio > args.max_aspect_ratio:
        issues.append(
            f"Aspect ratio {aspect_ratio:.2f}:1 exceeds max {args.max_aspect_ratio:.2f}:1 "
            "(too wide/short — narrow text column or adjust crop height)"
        )
    if args.min_aspect_ratio > 0 and aspect_ratio < args.min_aspect_ratio:
        issues.append(
            f"Aspect ratio {aspect_ratio:.2f}:1 is below min {args.min_aspect_ratio:.2f}:1 "
            "(too tall — tighten vertical framing or split clip)"
        )
    if codec != "h264" or pix_fmt != "yuv420p":
        issues.append(f"Expected h264/yuv420p, got {codec}/{pix_fmt}")
    if mean_diff > args.max_loop_diff:
        issues.append(
            f"Seamless loop diff {mean_diff:.4f} exceeds threshold {args.max_loop_diff:.4f}"
        )
    if args.expected_theme and detected_theme != args.expected_theme:
        issues.append(
            f"Canvas theme polarity is '{detected_theme}' ({bg_hex}), expected '{args.expected_theme}' "
            "(keep one consistent theme across the demo library)"
        )
    if args.max_bottom_dead_frac > 0 and bottom_dead_frac > args.max_bottom_dead_frac:
        issues.append(
            f"Unused bottom dead-space is {bottom_dead_frac * 100:.1f}% (exceeds {args.max_bottom_dead_frac * 100:.0f}% — "
            "tighten viewport height or vertical crop)"
        )

    if args.out_dir:
        extract_frames(args.mp4, args.out_dir, duration, args.timestamps, args.contact_sheet)
        print(f"Extracted QA PNGs to: {args.out_dir}")

    if issues:
        for issue in issues:
            print(f"FAIL: {issue}", file=sys.stderr)
        return 1

    print("PASS: All video encoding, framing, and seamless-loop checks passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
