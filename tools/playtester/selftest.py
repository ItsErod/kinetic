#!/usr/bin/env python3
"""Read environment and render a tiny diagnostic scene, never the game."""
import argparse
import fcntl
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from runner import BASE, GODOT, RUNS, TEMPLATES, available_ram, display, probe_renderer, render_env


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--no-render", action="store_true")
    args = parser.parse_args()
    rows = []
    def row(name, ok, message):
        rows.append((name, "OK" if ok else "FAIL", message))
    row("Python", sys.version_info >= (3, 9), sys.version.split()[0])
    for name in ("git", "flock", "nice", "Xvfb", "xvfb-run", "ffmpeg", "ffprobe", "ionice"):
        found = shutil.which(name)
        row(name, bool(found) or name == "ionice", found or ("optional, unavailable" if name == "ionice" else "missing"))
    try:
        version = subprocess.run([GODOT, "--version"], capture_output=True, text=True, timeout=10, check=True).stdout.strip()
        row("Godot", version.startswith("4.8.stable"), version)
    except Exception as exc:
        row("Godot", False, str(exc))
    ram = available_ram() / 1024**3
    row("RAM", ram >= 4.5, f"{ram:.2f} GiB available; 4 GiB reserved, 0.5 GiB start margin")
    for filename in ("linux_release.x86_64", "linux_debug.x86_64", "version.txt"):
        exists = (TEMPLATES / filename).is_file()
        row(filename, exists, "installed" if exists else "runner installs official templates on first run")
    RUNS.mkdir(parents=True, exist_ok=True)
    if not args.no_render:
        with (RUNS / "runner.lock").open("a") as lock:
            try:
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                with tempfile.TemporaryDirectory(prefix="selftest-", dir=BASE) as temporary:
                    folder = Path(temporary)
                    with display(folder / "xvfb.log") as screen:
                        env = render_env()
                        env["DISPLAY"] = screen
                        render_args, capture, driver = probe_renderer(folder, env)
                        row("Renderer", True, driver + ", capture=" + capture)
                    # Preserve diagnostic logs but not the probe movies.
                    for filename in ("renderer.log", "xvfb.log"):
                        if (folder / filename).exists():
                            shutil.copyfile(folder / filename, RUNS / ("selftest-" + filename))
            except Exception as exc:
                row("Renderer", False, str(exc))
    print(f"{'Check':26} {'Result':7} Detail")
    print("-" * 90)
    for name, status, detail in rows:
        print(f"{name:26} {status:7} {detail}")
    return int(any(status == "FAIL" for _, status, _ in rows))


if __name__ == "__main__":
    sys.exit(main())
