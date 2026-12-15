#!/usr/bin/env python3
from __future__ import annotations
import json
import os
import sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.expanduser("~/.config/menubar-tools/lib"))
sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))
import mbcommon as mb
import datetime
import subprocess

CACHE = os.path.expanduser("~/Library/Application Support/menubar-tools/network.json")


def get_wifi():
    """Return the current Wi-Fi link as a dict, or None when not on Wi-Fi."""
    def real():
        out = subprocess.run(["system_profiler", "SPAirPortDataType", "-json"],
                             capture_output=True, text=True, timeout=60).stdout
        for iface in json.loads(out)["SPAirPortDataType"][0].get("spairport_airport_interfaces", []):
            cur = iface.get("spairport_current_network_information")
            if cur and "spairport_signal_noise" in cur:
                return {"signal_noise": cur["spairport_signal_noise"],
                        "channel": cur.get("spairport_network_channel", "?"),
                        "rate": cur.get("spairport_network_rate", "?"),
                        "phymode": cur.get("spairport_network_phymode", "?")}
        return None
    return mb.fetch("wifi", real)


def read_cache():
    """Return the saved cache dict, or an empty dict."""
    try:
        with open(CACHE) as f:
            return json.load(f)
    except Exception:
        return {}


def read_speedtest():
    """Return the last speed test result, or None."""
    if mb.MOCK is not None:
        return mb.MOCK.get("speedtest")
    return read_cache().get("speedtest")


def now():
    """Return the current time, or the mock time."""
    if mb.MOCK is not None and mb.MOCK.get("now"):
        return datetime.datetime.fromisoformat(mb.MOCK["now"])
    return datetime.datetime.now()


def run_speedtest():
    """Run networkQuality once and save the result in the cache file."""
    out = subprocess.run(["networkQuality", "-s", "-c"], capture_output=True, text=True, timeout=120).stdout
    data = json.loads(out)
    cache = read_cache()
    cache["speedtest"] = {"at": now().isoformat(timespec="seconds"),
                          "dl_throughput": data["dl_throughput"], "ul_throughput": data["ul_throughput"],
                          "base_rtt": data["base_rtt"], "responsiveness": data.get("responsiveness")}
    os.makedirs(os.path.dirname(CACHE), exist_ok=True)
    with open(CACHE, "w") as f:
        json.dump(cache, f)


def mbps(bits):
    """Bits per second as text such as '412.3 Mbps'."""
    return "%.1f Mbps" % (float(bits) / 1000000)


def ago(then, current):
    """Short text for how long ago then was."""
    secs = int((current - then).total_seconds())
    if secs < 60:
        return "just now"
    if secs < 3600:
        return "%d min ago" % (secs // 60)
    if secs < 86400:
        return "%d h ago" % (secs // 3600)
    return "%d d ago" % (secs // 86400)


def wifi_lines(wifi):
    """Return (title, dropdown lines) for the Wi-Fi part."""
    if not wifi:
        return "No Wi-Fi | sfimage=wifi.slash", ["Not connected to Wi-Fi"]
    sig_text, noise_text = [p.strip() for p in wifi["signal_noise"].split("/")]
    signal, noise = int(sig_text.split()[0]), int(noise_text.split()[0])
    if signal >= -50:
        quality, color = "Excellent", "green"
    elif signal >= -60:
        quality, color = "Good", "green"
    elif signal >= -70:
        quality, color = "Fair", "orange"
    else:
        quality, color = "Weak", "red"
    return "%d dBm | sfimage=wifi" % signal, [
        "Wi-Fi: %s | color=%s" % (quality, color),
        "Signal: %d dBm, noise %d dBm, SNR %d dB" % (signal, noise, signal - noise),
        "Channel: %s" % wifi["channel"],
        "Link speed: %s Mbps (%s)" % (wifi["rate"], wifi["phymode"])]


def main():
    """Print the network menu, or run the speed test when asked."""
    if "--speedtest" in sys.argv:
        run_speedtest()
        return
    title, lines = wifi_lines(get_wifi())
    st = read_speedtest()
    if st:
        when = ago(datetime.datetime.fromisoformat(st["at"]), now())
        speed = "Last speed test: %s down, %s up, %d ms latency, %s" % (
            mbps(st["dl_throughput"]), mbps(st["ul_throughput"]), round(st["base_rtt"]), when)
    else:
        speed = "No speed test yet"
    print(title)
    print("---")
    for line in lines:
        print(line)
    print("---")
    print(speed)
    print("Run speed test (about 20 seconds) | bash=%s param1=--speedtest terminal=false refresh=true" % os.path.abspath(__file__))
    print("---")
    print("Refresh | refresh=true")


if __name__ == "__main__":
    mb.run(main)
