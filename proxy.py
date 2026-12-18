#!/usr/bin/env python3
"""HTTP server: serve index.html, accept ZIP upload, extract to /var/www/uploads.
No cgi module (removed in Python 3.13)."""
from __future__ import annotations

import os
import re
import shutil
import zipfile
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import unquote

UPLOAD_DIR = "/var/www/uploads"
os.makedirs(UPLOAD_DIR, exist_ok=True)


def _parse_multipart(content_type: str, body: bytes) -> tuple[str | None, bytes | None]:
    """Return (filename, file_bytes) from a single-file multipart/form-data body."""
    m = re.search(r'boundary="?([^";]+)"?', content_type)
    if not m:
        return None, None
    boundary = m.group(1).encode()
    delim = b"--" + boundary
    parts = body.split(delim)
    for part in parts:
        if b"\r\n\r\n" not in part:
            continue
        header_blob, payload = part.split(b"\r\n\r\n", 1)
        if b"filename=" not in header_blob:
            continue
        hm = re.search(rb'filename="([^"]*)"', header_blob)
        filename = hm.group(1).decode("utf-8", errors="replace") if hm else "upload.bin"
        payload = payload.rstrip(b"\r\n-")
        return os.path.basename(filename), payload
    return None, None


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path in ("/", "/index.html"):
            with open("/var/www/index.html", "rb") as f:
                data = f.read()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        else:
            self.send_response(404)
            self.end_headers()

    def do_POST(self):
        if self.path != "/upload":
            self.send_response(404)
            self.end_headers()
            return
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length)
        filename, payload = _parse_multipart(self.headers.get("Content-Type", ""), body)
        if not filename or payload is None:
            self.send_response(400)
            self.end_headers()
            self.wfile.write(b"no file")
            return

        dest = os.path.join(UPLOAD_DIR, filename)
        with open(dest, "wb") as f:
            f.write(payload)

        extracted: list[str] = []
        if filename.lower().endswith(".zip"):
            out_dir = os.path.join(UPLOAD_DIR, filename[:-4])
            os.makedirs(out_dir, exist_ok=True)
            with zipfile.ZipFile(dest, "r") as z:
                z.extractall(out_dir)
                extracted = z.namelist()

        msg = f"uploaded={filename}\nextracted={len(extracted)} files\n"
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.end_headers()
        self.wfile.write(msg.encode())


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
