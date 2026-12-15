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

VENV = os.path.expanduser("~/.config/menubar-tools/venv")
TOKENS = os.path.expanduser("~/.config/menubar-tools/garmin-tokens")
INSTALL = ("uv venv --python 3.12 ~/.config/menubar-tools/venv && "
           "uv pip install --python ~/.config/menubar-tools/venv/bin/python garminconnect")


def reexec_in_venv():
    """Switch to the venv python (it has garminconnect) when not already running in it."""
    py = os.path.join(VENV, "bin", "python")
    if os.path.exists(py) and os.path.realpath(sys.prefix) != os.path.realpath(VENV):
        os.execv(py, [py] + sys.argv)


def make_client(cfg, password, prompt_mfa=None):
    """Create a logged in Garmin client (loads saved tokens, or logs in and saves them)."""
    import garminconnect
    client = garminconnect.Garmin(cfg["garmin_email"], password, prompt_mfa=prompt_mfa)
    client.login(TOKENS)
    return client


def get_data(cfg, password):
    """Return (summary, sleep) for today."""
    def real():
        client = make_client(cfg, password)
        today = datetime.date.today().isoformat()
        return {"summary": client.get_user_summary(today), "sleep": client.get_sleep_data(today)}
    if mb.MOCK is not None:
        return mb.fetch("summary", None), mb.fetch("sleep", None)
    both = real()
    return both["summary"], both["sleep"]


def steps_short(n):
    """7421 -> '7.4k', 640 -> '640'."""
    return "%.1fk" % (n / 1000.0) if n >= 1000 else str(n)


def render(summary, sleep):
    """Print the menu from the Garmin data."""
    bb = summary.get("bodyBatteryMostRecentValue")
    high, low = summary.get("bodyBatteryHighestValue"), summary.get("bodyBatteryLowestValue")
    steps, goal = summary.get("totalSteps") or 0, summary.get("dailyStepGoal") or 0
    dto = (sleep or {}).get("dailySleepDTO") or {}
    secs = dto.get("sleepTimeSeconds")
    score = ((dto.get("sleepScores") or {}).get("overall") or {}).get("value")
    print("BB %s, %s steps | sfimage=bolt.heart" % (bb if bb is not None else "?", steps_short(steps)))
    print("---")
    if bb is None:
        print("Body battery: no data")
    else:
        print("Body battery: %s (high %s, low %s)" % (bb, high, low))
    pct = int(steps * 100 / goal) if goal else 0
    print("Steps: {:,} of {:,} ({}%)".format(steps, goal, pct))
    if secs:
        print("Sleep: score %s, %.1f h" % (score if score is not None else "n/a", secs / 3600.0))
    else:
        print("Sleep: no data")
    print("---")
    print("Refresh | refresh=true")


def setup_menu(need_password, need_email):
    """Print the set up menu for a missing password or email."""
    print("Garmin setup | sfimage=key")
    print("---")
    if need_password:
        for line in mb.setup_lines("Garmin password", "menubar.garmin"):
            print(line)
    if need_email:
        print("Garmin email is not set")
        print('Add "garmin_email": "you@example.com" to ~/.config/menubar-tools/config.json')
    print("---")
    print("Refresh | refresh=true")


def error_menu(text, extra=None):
    """Print a small error menu."""
    print("Garmin ? | sfimage=exclamationmark.triangle")
    print("---")
    print(text + " | color=orange")
    if extra:
        print(extra)
    print("Refresh | refresh=true")


def login_interactive(cfg, password):
    """Run from Terminal: log in with an MFA prompt and save the tokens."""
    make_client(cfg, password, prompt_mfa=lambda: input("Garmin MFA code: "))
    print("Logged in")


def main():
    """Print the Garmin menu."""
    cfg = mb.load_config({"garmin_email": ""})
    password = mb.keychain("menubar.garmin")
    if not password or not cfg.get("garmin_email"):
        setup_menu(not password, not cfg.get("garmin_email"))
        return
    if mb.MOCK is None:
        reexec_in_venv()
        try:
            import garminconnect  # noqa: F401
        except ImportError:
            print("Garmin setup | sfimage=key")
            print("---")
            print("Install the library, then click Refresh:")
            print(INSTALL + " | font=Menlo size=11 color=gray")
            print("Refresh | refresh=true")
            return
    if "--login" in sys.argv:
        login_interactive(cfg, password)
        return
    try:
        summary, sleep = get_data(cfg, password)
    except Exception:
        error_menu("Garmin: login failed or unreachable",
                   "Log in again (MFA code) | bash=%s param1=--login terminal=true" % os.path.abspath(__file__))
        return
    render(summary, sleep)


if __name__ == "__main__":
    mb.run(main)
