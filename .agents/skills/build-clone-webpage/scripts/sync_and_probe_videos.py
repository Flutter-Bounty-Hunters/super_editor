#!/usr/bin/env python3
"""Sync recorded clone demo MP4s into website/web/videos/<brand>/ and probe exact metadata.

Usage:
  python3 .agents/skills/build-clone-webpage/scripts/sync_and_probe_videos.py \
    app_clones/bear/doc/demos \
    website/web/videos/elephant
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path


def probe_mp4(path: Path) -> dict[str, object]:
    cmd = [
        "ffprobe",
        "-v",
        "error",
        "-select_streams",
        "v:0",
        "-show_entries",
        "stream=codec_name,pix_fmt,width,height,avg_frame_rate,duration",
        "-of",
        "json",
        str(path),
    ]
    result = subprocess.run(cmd, capture_output=True, text=True, check=True)
    payload = json.loads(result.stdout)
    streams = payload.get("streams") or []
    if not streams:
        raise RuntimeError(f"No video stream found in {path}")
    return streams[0]


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Copy recorded clone demo MP4s into website/web/videos/<brand>/ and probe dimensions.",
    )
    parser.add_argument("source_dir", type=Path, help="Directory containing approved *.mp4 demo clips")
    parser.add_argument("dest_dir", type=Path, help="Target website/web/videos/<brand> directory")
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Probe source MP4s without copying files",
    )
    args = parser.parse_args()

    if not args.source_dir.is_dir():
        print(f"Error: source directory not found: {args.source_dir}", file=sys.stderr)
        return 1

    mp4s = sorted(p for p in args.source_dir.iterdir() if p.is_file() and p.suffix.lower() == ".mp4")
    if not mp4s:
        print(f"Error: no .mp4 files found in {args.source_dir}", file=sys.stderr)
        return 1

    if not args.dry_run:
        args.dest_dir.mkdir(parents=True, exist_ok=True)

    brand_slug = args.dest_dir.name
    total_bytes = 0
    warnings: list[str] = []

    print(f"{'File':<42} {'Dims':<12} {'Codec/Fmt':<15} {'Dur(s)':>6} {'KB':>7}")
    print("-" * 88)

    dart_entries: list[str] = []
    for src in mp4s:
        target = args.dest_dir / src.name
        if not args.dry_run:
            shutil.copy2(src, target)

        info = probe_mp4(src if args.dry_run else target)
        width = int(info["width"])
        height = int(info["height"])
        codec = str(info.get("codec_name", "?"))
        pix_fmt = str(info.get("pix_fmt", "?"))
        duration = float(info.get("duration") or 0.0)
        size_bytes = src.stat().st_size
        total_bytes += size_bytes

        if codec != "h264" or pix_fmt != "yuv420p":
            warnings.append(f"{src.name}: expected h264/yuv420p for web autoplay, got {codec}/{pix_fmt}")
        if width % 2 != 0 or height % 2 != 0:
            warnings.append(f"{src.name}: odd dimensions {width}x{height} may fail in Safari/hardware decoders")

        print(f"{src.name:<42} {width}x{height:<7} {codec}/{pix_fmt:<10} {duration:6.1f} {size_bytes / 1024:7.1f}")
        dart_entries.append(
            f'  // {src.name}\n'
            f'  videoPath: "videos/{brand_slug}/{src.name}",\n'
            f'  videoWidth: {width},\n'
            f'  videoHeight: {height},'
        )

    print("-" * 88)
    print(f"Total: {len(mp4s)} clips, {total_bytes / (1024 * 1024):.2f} MB")
    if warnings:
        print("\nWarnings:")
        for w in warnings:
            print(f"  - {w}")

    print("\nDart catalog metadata snippet:")
    for entry in dart_entries:
        print(entry)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
