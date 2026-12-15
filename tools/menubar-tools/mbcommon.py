"""Shared helpers for the menu bar plugins (SwiftBar). Standard library only, runs on Python 3.9 and newer."""
from __future__ import annotations
import json
import os
import ssl
import subprocess
import sys
import urllib.request

sys.dont_write_bytecode = True

MOCK = None  # loaded from the --mock FILE argument


def arg_value(flag):
    """Return the argument that follows flag, or None."""
    if flag in sys.argv:
        i = sys.argv.index(flag)
        if i + 1 < len(sys.argv):
            return sys.argv[i + 1]
    return None


def init_mock():
    """Load the --mock fixture when it is given."""
    global MOCK
    path = arg_value("--mock")
    if path:
        with open(path) as f:
            MOCK = json.load(f)


def load_config(defaults):
    """Defaults overlaid with config.json (or with the mock config)."""
    cfg = dict(defaults)
    if MOCK is not None:
        cfg.update(MOCK.get("config", {}))
        return cfg
    try:
        with open(os.path.expanduser("~/.config/menubar-tools/config.json")) as f:
            cfg.update(json.load(f))
    except Exception:
        pass
    return cfg


def keychain(service):
    """Return a secret from the macOS Keychain, or None."""
    if MOCK is not None:
        return MOCK.get("keys", {}).get(service)
    try:
        r = subprocess.run(["security", "find-generic-password", "-s", service, "-w"],
                           capture_output=True, text=True, timeout=5)
    except Exception:
        return None
    out = r.stdout.strip()
    return out if r.returncode == 0 and out else None


def fetch(mock_key, real_fn):
    """Return MOCK[mock_key] in mock mode, otherwise the result of real_fn()."""
    if MOCK is not None:
        return MOCK.get(mock_key)
    return real_fn()


def http_get(url, headers=None, verify_tls=True, timeout=8):
    """GET a URL and return the body text."""
    ctx = None if verify_tls else ssl._create_unverified_context()
    req = urllib.request.Request(url, headers=headers or {})
    with urllib.request.urlopen(req, timeout=timeout, context=ctx) as resp:
        return resp.read().decode("utf-8", "replace")


def human(n):
    """Bytes as text, base 1024: 5242880 -> '5.0 MB', 512 -> '512 B'."""
    n = float(n)
    units = ["B", "KB", "MB", "GB", "TB", "PB"]
    i = 0
    while n >= 1024 and i < len(units) - 1:
        n /= 1024
        i += 1
    return "%d B" % n if i == 0 else "%.1f %s" % (n, units[i])


def setup_lines(what, service):
    """Dropdown lines that explain how to add a missing key."""
    return [what + " key is not set",
            "Run this in Terminal, then click Refresh:",
            "security add-generic-password -s %s -a menubar -w | font=Menlo size=11 color=gray" % service]


def setup_state(name, items):
    """Print the whole setup menu. items is a list of (what, service)."""
    print(name + " setup | sfimage=key")
    print("---")
    for what, service in items:
        for line in setup_lines(what, service):
            print(line)
    print("---")
    print("Refresh | refresh=true")


def run(main):
    """Load the mock file, run main(), and turn any error into a small error menu."""
    try:
        init_mock()
        main()
    except Exception as e:
        print("ERR | sfimage=exclamationmark.triangle")
        print("---")
        print("Error: " + str(e).replace("|", "/").replace("\n", " ")[:120])
        print("Refresh | refresh=true")
    sys.exit(0)
