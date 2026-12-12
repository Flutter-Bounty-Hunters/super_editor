#!/usr/bin/env python3
"""Zero-dependency static SPA preview server with HTTP Range support for MP4 playback.

Serves Flutter Web release builds (`website/build/web`) so deep-linked SPA routes
like `/elephant` fall back to `index.html` and Safari/iOS `<video>` elements receive
proper `206 Partial Content` responses.

Usage:
  python3 .agents/skills/build-clone-webpage/scripts/serve_spa_preview.py \
    website/build/web --host 0.0.0.0 --port 8080
"""

from __future__ import annotations

import argparse
import mimetypes
import os
import re
from http import HTTPStatus
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote, urlsplit

RANGE_RE = re.compile(r"^bytes=(\d*)-(\d*)$")

mimetypes.add_type("image/svg+xml", ".svg")
mimetypes.add_type("video/mp4", ".mp4")
mimetypes.add_type("application/wasm", ".wasm")
mimetypes.add_type("font/woff2", ".woff2")


class SpaRangeRequestHandler(SimpleHTTPRequestHandler):
    def _resolve_file(self) -> Path | None:
        raw_path = unquote(urlsplit(self.path).path)
        rel = raw_path.lstrip("/")
        root = Path(self.directory).resolve()

        candidate = (root / rel).resolve()
        try:
            candidate.relative_to(root)
        except ValueError:
            return None

        if candidate.is_file():
            return candidate
        if candidate.is_dir() and (candidate / "index.html").is_file():
            return candidate / "index.html"

        # If the path looks like an explicit missing asset (has a file extension), return 404.
        if Path(rel).suffix:
            return None

        # Otherwise treat as an SPA client-side route (e.g., /elephant) and serve index.html.
        index = root / "index.html"
        return index if index.is_file() else None

    def _serve(self, *, send_body: bool) -> None:
        file_path = self._resolve_file()
        if file_path is None:
            self.send_error(HTTPStatus.NOT_FOUND, "File not found")
            return

        file_size = file_path.stat().st_size
        ctype = self.guess_type(str(file_path))
        range_header = self.headers.get("Range")

        start = 0
        end = file_size - 1
        status = HTTPStatus.OK

        if range_header:
            match = RANGE_RE.match(range_header.strip())
            if not match:
                self.send_error(HTTPStatus.REQUESTED_RANGE_NOT_SATISFIABLE)
                return
            start_s, end_s = match.groups()
            if start_s == "" and end_s == "":
                self.send_error(HTTPStatus.REQUESTED_RANGE_NOT_SATISFIABLE)
                return
            if start_s == "":
                suffix_len = int(end_s)
                start = max(0, file_size - suffix_len)
                end = file_size - 1
            else:
                start = int(start_s)
                end = int(end_s) if end_s else file_size - 1

            if start >= file_size or end < start:
                self.send_response(HTTPStatus.REQUESTED_RANGE_NOT_SATISFIABLE)
                self.send_header("Content-Range", f"bytes */{file_size}")
                self.end_headers()
                return

            end = min(end, file_size - 1)
            status = HTTPStatus.PARTIAL_CONTENT

        content_length = end - start + 1
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Length", str(content_length))
        if status == HTTPStatus.PARTIAL_CONTENT:
            self.send_header("Content-Range", f"bytes {start}-{end}/{file_size}")
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()

        if not send_body:
            return

        with file_path.open("rb") as f:
            f.seek(start)
            remaining = content_length
            while remaining > 0:
                chunk = f.read(min(65536, remaining))
                if not chunk:
                    break
                self.wfile.write(chunk)
                remaining -= len(chunk)

    def do_HEAD(self) -> None:
        self._serve(send_body=False)

    def do_GET(self) -> None:
        self._serve(send_body=True)


def main() -> int:
    parser = argparse.ArgumentParser(description="Serve Flutter Web build with SPA fallback and Range support.")
    parser.add_argument("directory", type=Path, help="Path to website/build/web")
    parser.add_argument("--host", default="127.0.0.1", help="Bind host (use 0.0.0.0 for LAN/Tailscale preview)")
    parser.add_argument("--port", type=int, default=8080, help="Port to listen on (default: 8080)")
    args = parser.parse_args()

    root = args.directory.resolve()
    if not root.is_dir():
        raise SystemExit(f"Error: build directory not found: {root}")

    def handler_factory(*h_args, **h_kwargs):
        return SpaRangeRequestHandler(*h_args, directory=os.fspath(root), **h_kwargs)

    server = ThreadingHTTPServer((args.host, args.port), handler_factory)
    print(f"Serving {root} at http://{args.host}:{args.port}/ (SPA fallback + HTTP Range enabled)")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nStopped.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
