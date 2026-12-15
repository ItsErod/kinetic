#!/usr/bin/python3
"""KINETIC per-machine status endpoint (read only, no controls, no secrets).

Serves the same card JSON the Worker Monitor app builds for this machine:
  GET /v1/status  ->  {"machine": "<id>", "generated": "<time>", "card": {...}, "peers": {"<id>": {"reachable": true, "ms": 31, "checked": "<time>"}}}
Optional --peer id=ip (repeatable) makes this machine also report whether other tailnet machines answer a tailscale ping (no SSH, no credentials).
It runs a producer command (the monitor app with --print-card) and caches its output for a few seconds.
It binds to this machine's Tailscale IP only and answers only the addresses in --allow, so nothing else can read it.
The same script works for any machine: change --cmd (and --port) for the Xeon or the PC.

Example:
  kinetic_status_server.py --cmd "/Applications/KINETIC Workers.app/Contents/MacOS/kinetic-workers-mac --print-card" --allow 100.83.2.50
"""
import argparse
import json
import re
import shlex
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

TAILSCALE = ["/Applications/Tailscale.app/Contents/MacOS/Tailscale", "tailscale"]


CGNAT = re.compile(r"\b(100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d+\.\d+)\b")


def tailscale_ip():
    """This machine's Tailscale address: read from the network interfaces first, then from the tailscale CLI."""
    for cmd in (["/sbin/ifconfig"], ["ip", "-4", "-o", "addr"], [TAILSCALE[0], "ip", "-4"], [TAILSCALE[1], "ip", "-4"]):
        try:
            out = subprocess.run(cmd, capture_output=True, text=True, timeout=8).stdout
        except Exception:
            continue
        m = CGNAT.search(out)
        if m:
            return m.group(1)
    return ""


class Peers:
    """Pings other tailnet machines in the background and remembers the last answer."""

    def __init__(self, peers):
        self.peers = peers
        self.state = {}
        if peers:
            threading.Thread(target=self.loop, daemon=True).start()

    def ping(self, ip):
        for exe in TAILSCALE:
            try:
                out = subprocess.run([exe, "ping", "-c", "1", "--timeout", "4s", ip], capture_output=True, text=True, timeout=12)
            except Exception:
                continue
            text = out.stdout + out.stderr
            if "pong from" in text:
                ms = 0
                try:
                    ms = int(float(text.split(" in ")[-1].strip().split("ms")[0]))
                except Exception:
                    pass
                return True, ms
            break
        # fallback: plain ICMP ping over the tailnet (the Tailscale CLI can fail under launchd)
        wait = "2000" if sys.platform == "darwin" else "2"
        try:
            out = subprocess.run(["ping", "-c", "1", "-W", wait, ip], capture_output=True, text=True, timeout=8)
            if out.returncode == 0:
                m = re.search(r"time[=<]([0-9.]+)", out.stdout)
                return True, int(float(m.group(1))) if m else 0
        except Exception:
            pass
        return False, 0

    def loop(self):
        while True:
            for pid, ip in self.peers.items():
                ok, ms = self.ping(ip)
                self.state[pid] = {"reachable": ok, "ms": ms, "checked": time.strftime("%Y-%m-%d %H:%M:%S")}
            time.sleep(15)


class Producer:
    def __init__(self, cmd, ttl, peers=None):
        self.peers = peers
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
                body = json.dumps({"machine": card.get("id", ""), "generated": time.strftime("%Y-%m-%d %H:%M:%S"), "card": card, "peers": dict(self.peers.state) if self.peers else {}}).encode()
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
    ap.add_argument("--peer", action="append", default=[], help="id=ip of another machine to ping, repeatable")
    ap.add_argument("--bind", default="", help="bind address (default: this machine's Tailscale IP)")
    ap.add_argument("--ttl", type=float, default=3.0)
    a = ap.parse_args()
    while True:
        ip = a.bind or tailscale_ip()
        if ip:
            break
        time.sleep(20)
    allow = set(x.strip() for x in a.allow.split(",") if x.strip()) | {ip}
    srv = HTTPServer((ip, a.port), make_handler(Producer(a.cmd, a.ttl, Peers(dict(x.split("=", 1) for x in a.peer if "=" in x))), allow))
    print("status server on %s:%d allowing %s" % (ip, a.port, ",".join(sorted(allow))), flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    sys.exit(main())
