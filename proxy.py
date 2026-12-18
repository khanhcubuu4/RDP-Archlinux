#!/usr/bin/env python3
"""HTTP server: serve index.html, accept ZIP upload, extract to /var/www/uploads."""
from http.server import HTTPServer, BaseHTTPRequestHandler
import cgi
import os
import zipfile
import shutil

UPLOAD_DIR = "/var/www/uploads"
os.makedirs(UPLOAD_DIR, exist_ok=True)


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/" or self.path == "/index.html":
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
        form = cgi.FieldStorage(
            fp=self.rfile,
            headers=self.headers,
            environ={"REQUEST_METHOD": "POST"},
        )
        if "file" not in form:
            self.send_response(400)
            self.end_headers()
            self.wfile.write(b"no file")
            return
        fileitem = form["file"]
        filename = os.path.basename(fileitem.filename)
        dest = os.path.join(UPLOAD_DIR, filename)
        with open(dest, "wb") as f:
            shutil.copyfileobj(fileitem.file, f)

        extracted = []
        if filename.lower().endswith(".zip"):
            out_dir = os.path.join(UPLOAD_DIR, filename[:-4])
            os.makedirs(out_dir, exist_ok=True)
            with zipfile.ZipFile(dest, "r") as z:
                z.extractall(out_dir)
                extracted = z.namelist()

        body = f"uploaded={filename}\nextracted={len(extracted)} files\n"
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.end_headers()
        self.wfile.write(body.encode())


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
