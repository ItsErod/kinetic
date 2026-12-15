#!/usr/bin/python3
"""KINETIC per-machine status endpoint (read only, no controls, no secrets).

Serves the same card JSON the Worker Monitor app builds for this machine:
  GET /v1/status  ->  {"machine": "<id>", "generated": "<time>", "card": {...}}
It runs a producer command (the monitor app with --print-card) and caches its output for a few seconds.
It binds to this machine's Tailscale IP only and answers only the addresses in --allow, so nothing else can read it.
The same script works for any machine: change --cmd (and --port) for the Xeon or the PC.

Example:
  kinetic_status_server.py --cmd "/Applications/KINETIC Workers.app/Contents/MacOS/kinetic-workers-mac --print-card" --allow 100.83.2.50
"""
import argparse
import json
import shlex
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

TAILSCALE = ["/Applications/Tailscale.app/Contents/MacOS/Tailscale", "tailscale"]


def tailscale_ip():
    for exe in TAILSCALE:
        try:
            out = subprocess.run([exe, "ip", "-4"], capture_output=True, text=True, timeout=8)
            ip = out.stdout.strip().splitlines()[0].strip() if out.stdout.strip() else ""
            if ip.startswith("100."):
                return ip
        except Exception:
            continue
    return ""


class Producer:
    def __init__(self, cmd, ttl):
        self.cmd = shlex.split(cmd)
        self.ttl = ttl
        self.lock = threading.Lock()
        self.at = 0.0
        self.body = b""

    def get(self):
        with self.lock:
            if self.body and time.time() - self.at < self.ttl:
                return self.body
            try:
                out = subprocess.run(self.cmd, capture_output=True, text=True, timeout=20)
                card = json.loads(out.stdout)
                body = json.dumps({"machine": card.get("id", ""), "generated": time.strftime("%Y-%m-%d %H:%M:%S"), "card": card}).encode()
                self.body, self.at = body, time.time()
            except Exception as e:
                if not self.body:
                    return json.dumps({"error": "producer failed: " + str(e)[:80]}).encode()
            return self.body


def make_handler(producer, allow):
    class H(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def _send(self, code, body):
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            if self.client_address[0] not in allow:
                return self._send(403, b'{"error":"not allowed"}')
            if self.path.split("?")[0] == "/v1/status":
                return self._send(200, producer.get())
            return self._send(404, b'{"error":"not found"}')

        def _no(self):
            self._send(405, b'{"error":"read only"}')

        do_POST = do_PUT = do_DELETE = do_PATCH = _no

    return H


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cmd", required=True, help="command that prints the card JSON")
    ap.add_argument("--port", type=int, default=8791)
    ap.add_argument("--allow", default="", help="comma separated client IPs that may read (this machine is always allowed)")
    ap.add_argument("--ttl", type=float, default=3.0)
    a = ap.parse_args()
    while True:
        ip = tailscale_ip()
        if ip:
            break
        time.sleep(20)
    allow = set(x.strip() for x in a.allow.split(",") if x.strip()) | {ip}
    srv = HTTPServer((ip, a.port), make_handler(Producer(a.cmd, a.ttl), allow))
    print("status server on %s:%d allowing %s" % (ip, a.port, ",".join(sorted(allow))), flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    sys.exit(main())
