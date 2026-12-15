#!/usr/bin/env python3
from __future__ import annotations
import json
import os
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.expanduser("~/.config/menubar-tools/lib"))
sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))
import mbcommon as mb
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

DEFAULTS = {
    "truenas_url": "https://homescale",
    "truenas_verify_tls": False,
    "plex_url": "http://homescale:32400",
    "qbit_url": "http://homescale:8080",
}


def get_pools(cfg):
    """Return the TrueNAS pool list, or None when the key is missing."""
    key = mb.keychain("menubar.truenas")
    if not key:
        return None
    url = cfg["truenas_url"] + "/api/v2.0/pool"
    headers = {"Authorization": "Bearer " + key}
    return mb.fetch("truenas_pools", lambda: json.loads(
        mb.http_get(url, headers=headers, verify_tls=cfg["truenas_verify_tls"])))


def parse_plex(xml_text):
    """Turn the Plex sessions XML into a list of stream dicts."""
    streams = []
    for video in ET.fromstring(xml_text).findall("Video"):
        user = video.find("User")
        player = video.find("Player")
        show = video.get("grandparentTitle")
        name = (show + " - " + video.get("title", "")) if show else video.get("title", "?")
        streams.append({
            "user": user.get("title", "?") if user is not None else "?",
            "player": player.get("title", "?") if player is not None else "?",
            "state": player.get("state", "?") if player is not None else "?",
            "name": name,
        })
    return streams


def get_plex(cfg):
    """Return the list of Plex streams, or None when the token is missing."""
    token = mb.keychain("menubar.plex")
    if not token:
        return None
    url = cfg["plex_url"] + "/status/sessions?X-Plex-Token=" + urllib.parse.quote(token)
    return parse_plex(mb.fetch("plex_sessions_xml", lambda: mb.http_get(url)))


def qbit_real(cfg, user, password):
    """Log in to qBittorrent and return (transfer info, active torrents)."""
    opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor())
    form = urllib.parse.urlencode({"username": user, "password": password}).encode()
    opener.open(cfg["qbit_url"] + "/api/v2/auth/login", data=form, timeout=8).read()
    transfer = json.loads(opener.open(cfg["qbit_url"] + "/api/v2/transfer/info", timeout=8).read().decode())
    torrents = json.loads(opener.open(cfg["qbit_url"] + "/api/v2/torrents/info?filter=active", timeout=8).read().decode())
    return transfer, torrents


def get_qbit(cfg):
    """Return (transfer, torrents), or None when the user or password is missing."""
    user = mb.keychain("menubar.qbit.user")
    password = mb.keychain("menubar.qbit")
    if not user or not password:
        return None
    if mb.MOCK is not None:
        return mb.MOCK.get("qbit_transfer"), mb.MOCK.get("qbit_torrents")
    return qbit_real(cfg, user, password)


def collect(name, fn, cfg):
    """Run one source. Returns (status, value): ok, missing or down."""
    try:
        value = fn(cfg)
    except Exception:
        return "down", None
    return ("missing", None) if value is None else ("ok", value)


def main():
    """Print the NAS menu."""
    cfg = mb.load_config(DEFAULTS)
    t_state, pools = collect("TrueNAS", get_pools, cfg)
    p_state, streams = collect("Plex", get_plex, cfg)
    q_state, qbit = collect("qBittorrent", get_qbit, cfg)
    if t_state == p_state == q_state == "missing":
        mb.setup_state("NAS", [("TrueNAS API", "menubar.truenas"), ("Plex token", "menubar.plex"),
                               ("qBittorrent password", "menubar.qbit"), ("qBittorrent user name", "menubar.qbit.user")])
        return
    lines = []
    title = "NAS ?"
    params = ""
    if t_state == "ok":
        good = all(p.get("status") == "ONLINE" and p.get("healthy") for p in pools)
        title = "NAS ok" if good else "NAS PROBLEM"
        params = "" if good else " color=red"
        for p in pools:
            size, used = p.get("size", 0), p.get("allocated", 0)
            pct = int(used * 100 / size) if size else 0
            color = "green" if p.get("healthy") else "red"
            lines.append("Pool %s: %s, %d%% used (%s of %s) | color=%s" % (
                p.get("name", "?"), p.get("status", "?"), pct, mb.human(used), mb.human(size), color))
    elif t_state == "down":
        lines.append("TrueNAS: unreachable | color=orange")
    else:
        lines.extend(mb.setup_lines("TrueNAS API", "menubar.truenas"))
    lines.append("---")
    if p_state == "ok":
        if streams:
            title += " P%d" % len(streams)
            lines.append("Plex: %d playing" % len(streams))
            for s in streams:
                lines.append("  %s: %s on %s (%s)" % (s["user"], s["name"], s["player"], s["state"]))
        else:
            lines.append("Plex: nothing playing")
    elif p_state == "down":
        lines.append("Plex: unreachable | color=orange")
    else:
        lines.extend(mb.setup_lines("Plex token", "menubar.plex"))
    lines.append("---")
    if q_state == "ok":
        transfer, torrents = qbit
        down, up = transfer.get("dl_info_speed", 0), transfer.get("up_info_speed", 0)
        if down > 0:
            title += " D%s/s" % mb.human(down)
        lines.append("qBittorrent: down %s/s, up %s/s, %d active" % (mb.human(down), mb.human(up), len(torrents)))
        for t in torrents:
            lines.append("  %s %d%% %s/s" % (t.get("name", "?"), int(t.get("progress", 0) * 100), mb.human(t.get("dlspeed", 0))))
    elif q_state == "down":
        lines.append("qBittorrent: unreachable | color=orange")
    else:
        lines.extend(mb.setup_lines("qBittorrent password", "menubar.qbit"))
        lines.append("Then also add the user name the same way, with service menubar.qbit.user")
    print(title + " | sfimage=externaldrive.fill" + params)
    print("---")
    for line in lines:
        print(line)
    print("---")
    print("Refresh | refresh=true")


if __name__ == "__main__":
    mb.run(main)
