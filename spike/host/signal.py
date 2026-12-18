#!/usr/bin/env python3
"""Spike-only local signaling + log collector. No auth, no TLS. Stdlib only.

  python3 signal.py <port> <results_dir>

POST /offer?room=R  (browser)   GET /offer?room=R  (sender, 204 until present)
POST /answer?room=R (sender)    GET /answer?room=R (browser, 204 until present)
POST /log?name=N    appends one JSON line to <results_dir>/<N>.jsonl (server receive time added)
POST /frame?name=N&seq=S  saves PNG body to <results_dir>/decoded/<N>/<S>.png
GET  /<file>        serves files from this directory (receiver.html)
"""
import json
import os
import sys
import time
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

HERE = os.path.dirname(os.path.abspath(__file__))
RESULTS = os.path.abspath(sys.argv[2]) if len(sys.argv) > 2 else os.path.join(HERE, "results")
rooms = {}


class H(SimpleHTTPRequestHandler):
    def __init__(self, *a, **k):
        super().__init__(*a, directory=HERE, **k)

    def log_message(self, *a):
        pass

    def _q(self):
        u = urlparse(self.path)
        return u.path, {k: v[0] for k, v in parse_qs(u.query).items()}

    def _send(self, code, body=b"", ctype="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        path, q = self._q()
        if path in ("/offer", "/answer"):
            v = rooms.get((q.get("room"), path))
            return self._send(200, v) if v else self._send(204)
        return super().do_GET()

    def do_POST(self):
        path, q = self._q()
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        if path in ("/offer", "/answer"):
            rooms[(q.get("room"), path)] = body
        elif path == "/log":
            name = os.path.basename(q.get("name", "log"))
            rec = json.loads(body or b"{}")
            rec["server_ms"] = int(time.time() * 1000)
            os.makedirs(RESULTS, exist_ok=True)
            with open(os.path.join(RESULTS, name + ".jsonl"), "a") as f:
                f.write(json.dumps(rec) + "\n")
        elif path == "/frame":
            d = os.path.join(RESULTS, "decoded", os.path.basename(q.get("name", "x")))
            os.makedirs(d, exist_ok=True)
            with open(os.path.join(d, "%06d.png" % int(q.get("seq", 0))), "wb") as f:
                f.write(body)
        else:
            return self._send(404)
        self._send(200, b"{}")


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8088
    print(f"signal on :{port}, results -> {RESULTS}", flush=True)
    ThreadingHTTPServer(("0.0.0.0", port), H).serve_forever()
