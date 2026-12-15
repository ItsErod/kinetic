#!/usr/bin/env python3
from __future__ import annotations
import json
import os
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.expanduser("~/.config/menubar-tools/lib"))
sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))
import mbcommon as mb
import subprocess

DEFAULTS = {"atera_ticket_url": "https://app.atera.com/new/ticket/{id}"}
API = "https://app.atera.com/api/v3/tickets?ticketStatus=%s&page=%d&itemsInPage=50"
STATE = os.path.expanduser("~/Library/Application Support/menubar-tools/atera.json")


def auth_headers(key):
    """Request headers: a JWT key is sent as Bearer, an older key as X-API-KEY."""
    headers = {"Accept": "application/json"}
    if key.startswith("eyJ"):
        headers["Authorization"] = "Bearer " + key
    else:
        headers["X-API-KEY"] = key
    return headers


def get_tickets(mock_key, status, key):
    """Return the ticket result for a status, merging the last page when there are several."""
    def real():
        headers = auth_headers(key)
        data = json.loads(mb.http_get(API % (status, 1), headers=headers))
        pages = int(data.get("totalPages", 1))
        if pages > 1:
            last = json.loads(mb.http_get(API % (status, pages), headers=headers))
            data["items"] = list(data.get("items", [])) + list(last.get("items", []))
        return data
    return mb.fetch(mock_key, real)


def load_last_id(path):
    """Return the last seen ticket id, or None when there is no state file."""
    try:
        with open(path) as f:
            return int(json.load(f)["last_id"])
    except Exception:
        return None


def save_last_id(path, last_id):
    """Save the highest ticket id seen."""
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    with open(path, "w") as f:
        json.dump({"last_id": last_id}, f)


def describe(t):
    """One ticket as '#id title (customer)'."""
    return "#%s %s (%s)" % (t["TicketID"], t.get("TicketTitle", "?"), t.get("CustomerName", "?"))


def notify(title, text):
    """Show a macOS notification (printed to stderr in mock mode)."""
    if mb.MOCK is not None:
        print("[mock] notify: %s | %s" % (title, text), file=sys.stderr)
        return
    clean = text.replace("\\", "\\\\").replace('"', '\\"')
    script = 'display notification "%s" with title "%s"' % (clean, title.replace('"', ""))
    subprocess.run(["osascript", "-e", script], timeout=10)


def check_new(items, path):
    """Notify about tickets newer than the saved id, then save the highest id."""
    if not items:
        return
    top = max(int(t["TicketID"]) for t in items)
    last = load_last_id(path)
    if last is not None:
        new = sorted([t for t in items if int(t["TicketID"]) > last], key=lambda t: -int(t["TicketID"]))
        if len(new) == 1:
            notify("New Atera ticket", describe(new[0]))
        elif new:
            notify("%d new Atera tickets" % len(new), describe(new[0]))
    if last is None or top > last:
        save_last_id(path, top)


def main():
    """Print the Atera menu."""
    cfg = mb.load_config(DEFAULTS)
    key = mb.keychain("menubar.atera")
    if not key:
        mb.setup_state("Atera", [("Atera API", "menubar.atera")])
        return
    try:
        opened = get_tickets("tickets_open", "Open", key)
        pending = get_tickets("tickets_pending", "Pending", key)
    except Exception:
        print("Atera ? | sfimage=exclamationmark.triangle")
        print("---")
        print("Atera: unreachable | color=orange")
        print("Refresh | refresh=true")
        return
    items = list(opened.get("items", []))
    check_new(items, mb.arg_value("--state") or STATE)
    count = int(opened.get("totalItemCount", len(items)))
    print("%d open | sfimage=%s" % (count, "tray.full" if count else "tray"))
    print("---")
    print("Open tickets: %d" % count)
    print("Pending tickets: %d" % int(pending.get("totalItemCount", 0)))
    print("---")
    for t in sorted(items, key=lambda t: -int(t["TicketID"]))[:10]:
        href = cfg["atera_ticket_url"].replace("{id}", str(t["TicketID"]))
        print("#%s %s: %s (%s) | href=%s" % (t["TicketID"], t.get("TicketPriority", "?"), t.get("TicketTitle", "?"), t.get("CustomerName", "?"), href))
    print("---")
    print("Refresh | refresh=true")


if __name__ == "__main__":
    mb.run(main)
