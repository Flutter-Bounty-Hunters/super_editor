#!/usr/bin/env python3
"""Validates a clone_spec/ dossier for completeness, integrity, and media size hygiene.

Usage:
  validate_clone_spec.py <path/to/clone_spec> [--max-media-mb 4.0]
"""

import argparse
import json
import os
import re
import sys

REQUIRED_SPEC_FILES = [
    "visual_spec.md",
    "design_tokens.json",
    "ux_behaviors.md",
    "content_and_formatting_matrix.md",
    "unknowns.md",
    "sources.md",
]

REQUIRED_MATRIX_SECTIONS = [
    "Inline",
    "Block",
    "Table",
    "Embed",
]


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate a clone_spec/ directory.")
    parser.add_argument("spec_dir", help="Path to app_clones/<clone>/doc/clone_spec")
    parser.add_argument("--max-media-mb", type=float, default=4.0, help="Warn/fail threshold for total media MB")
    parser.add_argument(
        "--require-blueprints",
        action="store_true",
        help="Fail instead of warning if media.blueprints is empty (recommended for new specs)",
    )
    args = parser.parse_args()

    spec_dir = os.path.abspath(args.spec_dir)
    errors: list[str] = []
    warnings: list[str] = []

    manifest_path = os.path.join(spec_dir, "manifest.json")
    if not os.path.isfile(manifest_path):
        print(f"FAIL: Missing {manifest_path}")
        return 1

    try:
        manifest = json.load(open(manifest_path, encoding="utf-8"))
    except Exception as e:
        print(f"FAIL: Invalid JSON in manifest.json: {e}")
        return 1

    # 1. Check required spec files exist and are non-empty
    spec_files_map = manifest.get("spec_files", {})
    for req in REQUIRED_SPEC_FILES:
        full = os.path.join(spec_dir, req)
        if not os.path.isfile(full):
            errors.append(f"Missing required spec file: {req}")
        elif os.path.getsize(full) < 100:
            errors.append(f"Spec file appears too small/stubbed ({os.path.getsize(full)} B): {req}")
        if req not in spec_files_map.values():
            warnings.append(f"{req} exists but is not registered in manifest.json spec_files")

    # 1b. Check scope.md (binary In Scope / Out of Scope boundary; allow legacy feature_tiers.md with warning)
    scope_path = os.path.join(spec_dir, "scope.md")
    legacy_tiers_path = os.path.join(spec_dir, "feature_tiers.md")
    if os.path.isfile(scope_path):
        if os.path.getsize(scope_path) < 100:
            errors.append(f"Spec file appears too small/stubbed ({os.path.getsize(scope_path)} B): scope.md")
        else:
            scope_text = open(scope_path, encoding="utf-8").read().lower()
            if "in scope" not in scope_text:
                errors.append("scope.md missing 'In Scope' section")
            if "out of scope" not in scope_text:
                errors.append("scope.md missing 'Out of Scope' section")
        if "scope.md" not in spec_files_map.values():
            warnings.append("scope.md exists but is not registered in manifest.json spec_files")
    elif os.path.isfile(legacy_tiers_path):
        warnings.append("Using legacy feature_tiers.md; migrate to binary In Scope / Out of Scope scope.md")
        if "feature_tiers.md" not in spec_files_map.values():
            warnings.append("feature_tiers.md exists but is not registered in manifest.json spec_files")
    else:
        errors.append("Missing required spec file: scope.md")

    # 2. Validate design_tokens.json structure & hex citation discipline
    tokens_path = os.path.join(spec_dir, "design_tokens.json")
    if os.path.isfile(tokens_path):
        try:
            tokens = json.load(open(tokens_path, encoding="utf-8"))
            for key in ("target_version", "sampling_method", "themes", "typography", "layout_and_radii"):
                if key not in tokens:
                    errors.append(f"design_tokens.json missing required top-level key: '{key}'")
            raw_tokens = json.dumps(tokens)
            hex_count = len(re.findall(r"#[0-9A-Fa-f]{6}", raw_tokens))
            if hex_count < 6:
                warnings.append(f"design_tokens.json has very few hex tokens ({hex_count}); verify pixel sampling")
        except Exception as e:
            errors.append(f"Invalid JSON in design_tokens.json: {e}")

    # 3. Validate content_and_formatting_matrix.md covers all 4 mandatory buckets
    matrix_path = os.path.join(spec_dir, "content_and_formatting_matrix.md")
    if os.path.isfile(matrix_path):
        matrix_text = open(matrix_path, encoding="utf-8").read()
        for sec in REQUIRED_MATRIX_SECTIONS:
            if sec.lower() not in matrix_text.lower():
                errors.append(f"content_and_formatting_matrix.md missing coverage for '{sec}' bucket")

    # 3b. Validate visual_spec.md grounds shell chrome in screenshots and avoids invented host chrome
    visual_path = os.path.join(spec_dir, "visual_spec.md")
    if os.path.isfile(visual_path):
        visual_text = open(visual_path, encoding="utf-8").read()
        shell_match = re.search(r"##\s*1\.[^\n]*\n(.*?)(?=\n##\s*2\.|\Z)", visual_text, re.S)
        if shell_match:
            shell_section = shell_match.group(1)
            if not re.search(r"\bS\d{2}\b", shell_section):
                warnings.append("visual_spec.md §1 (Window Shell) does not cite any screenshot ID (e.g., S01)")
            invented_phrases = (
                "host chrome",
                "showcase app context",
                "optional read-only",
                "minimal host header",
            )
            for phrase in invented_phrases:
                if phrase in shell_section.lower():
                    errors.append(
                        f"visual_spec.md §1 appears to prescribe invented chrome ('{phrase}'); "
                        "document only chrome visible in vetted target-app screenshots"
                    )

    # 4. Validate media files referenced in manifest.json exist & check size budget
    media = manifest.get("media", {})
    screenshots = media.get("screenshots", [])
    blueprints = media.get("blueprints", [])
    clips = media.get("clips", [])
    if not screenshots:
        errors.append("manifest.json lists 0 screenshots; visual specs must be grounded in screenshots")

    total_bytes = 0
    seen_ids: set[str] = set()
    for s in screenshots:
        sid = s.get("id", "<missing>")
        if sid in seen_ids:
            errors.append(f"Duplicate screenshot id: {sid}")
        seen_ids.add(sid)
        rel = s.get("path", "")
        full = os.path.join(spec_dir, rel)
        if not os.path.isfile(full):
            errors.append(f"Missing screenshot {sid}: {rel}")
        else:
            sz = os.path.getsize(full)
            total_bytes += sz
            if sz > 600 * 1024:
                warnings.append(f"Screenshot {sid} ({rel}) is large ({sz // 1024} KB); consider compressing")

    if not blueprints:
        msg = (
            "manifest.json lists 0 media.blueprints entries; run the 3-stage blueprint & painted spec "
            "pipeline (references/blueprint-pipeline.md) to lock shell geometry, hit targets, and scale"
        )
        if args.require_blueprints:
            errors.append(msg)
        else:
            warnings.append(msg)
    else:
        seen_bp_ids: set[str] = set()
        for bp in blueprints:
            bid = bp.get("id", "<missing>")
            if bid in seen_bp_ids:
                errors.append(f"Duplicate blueprint id: {bid}")
            seen_bp_ids.add(bid)
            ref_sid = bp.get("screenshot_id", "")
            if ref_sid and ref_sid not in seen_ids:
                errors.append(f"Blueprint {bid} references unknown screenshot_id: {ref_sid}")
            for field in ("wireframe_overlay", "layout_wireframe", "painted", "painted_with_blueprint"):
                rel = bp.get(field, "")
                if not rel:
                    errors.append(f"Blueprint {bid} missing '{field}' path")
                    continue
                full = os.path.join(spec_dir, rel)
                if not os.path.isfile(full):
                    errors.append(f"Missing blueprint {bid} {field}: {rel}")
                else:
                    sz = os.path.getsize(full)
                    total_bytes += sz
                    if sz > 800 * 1024:
                        warnings.append(f"Blueprint {bid} {field} ({rel}) is large ({sz // 1024} KB)")

    for c in clips:
        cid = c.get("id", "<missing>")
        for field in ("path", "filmstrip"):
            rel = c.get(field, "")
            if not rel:
                errors.append(f"Clip {cid} missing '{field}' entry")
                continue
            full = os.path.join(spec_dir, rel)
            if not os.path.isfile(full):
                errors.append(f"Missing clip {cid} {field}: {rel}")
            else:
                sz = os.path.getsize(full)
                total_bytes += sz
                if field == "path" and sz > 1500 * 1024:
                    warnings.append(f"Clip {cid} ({rel}) is large ({sz // 1024} KB); trim or lower bitrate")

    total_mb = total_bytes / (1024 * 1024)
    if total_mb > args.max_media_mb:
        warnings.append(f"Total media size ({total_mb:.2f} MB) exceeds {args.max_media_mb:.2f} MB budget")

    # 5. Summary report
    target = manifest.get("target", {})
    print(f"Clone Spec: {target.get('app_name', '?')} ({target.get('version', '?')}) [{target.get('platform', '?')}]")
    print(f"Status: {manifest.get('status', '?')}")
    print(
        f"Spec files: {len(spec_files_map)} | Screenshots: {len(screenshots)} | "
        f"Blueprints: {len(blueprints)} | Clips: {len(clips)} | Media: {total_mb:.2f} MB"
    )

    for w in warnings:
        print(f"WARN: {w}")
    for e in errors:
        print(f"ERROR: {e}")

    if errors:
        print("VALIDATION FAILED")
        return 1

    print("VALIDATION PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
