"""Tiny local web server for the Employee Management System.

Serves the site on every network interface (so a phone on the same Wi-Fi /
hotspot can open it) and stores the employee list in employees.json so the
laptop and the phone see the same data.
"""

import json
import os
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DATA_FILE = ROOT / "employees.json"
API_PATH = "/api/employees"


def read_employees():
    try:
        data = json.loads(DATA_FILE.read_text(encoding="utf-8"))
        return data if isinstance(data, list) else []
    except (OSError, ValueError):
        return []


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def end_headers(self):
        # Always fetch fresh files from the laptop.
        self.send_header("Cache-Control", "no-store, max-age=0")
        super().end_headers()

    def send_json(self, status, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path.split("?", 1)[0] == API_PATH:
            self.send_json(200, read_employees())
        else:
            super().do_GET()

    def do_POST(self):
        if self.path.split("?", 1)[0] != API_PATH:
            self.send_json(404, {"error": "Not found"})
            return

        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length <= 0 or length > 2_000_000:
                raise ValueError("Invalid body size")
            payload = json.loads(self.rfile.read(length).decode("utf-8"))
            if not isinstance(payload, list):
                raise ValueError("Expected a list")
            for item in payload:
                if not isinstance(item, dict):
                    raise ValueError("Invalid employee")
                for key in ("id", "name", "email", "phone", "job"):
                    if key not in item:
                        raise ValueError("Missing field: " + key)
        except (ValueError, UnicodeDecodeError) as error:
            self.send_json(400, {"error": str(error)})
            return

        try:
            temp = DATA_FILE.with_suffix(".json.tmp")
            temp.write_text(json.dumps(payload, indent=2), encoding="utf-8")
            os.replace(temp, DATA_FILE)
        except OSError as error:
            self.send_json(500, {"error": str(error)})
            return

        self.send_json(200, {"ok": True, "count": len(payload)})


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8123
    server = ThreadingHTTPServer(("0.0.0.0", port), Handler)
    print("Serving on http://0.0.0.0:%d (data: %s)" % (port, DATA_FILE.name), flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nServer stopped.")
    finally:
        server.server_close()
