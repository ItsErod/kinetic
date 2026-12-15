#!/usr/bin/env python3
"""Prints the Xeon worker card as JSON (read only, stdlib only, no secrets).

Finds the worker's state files defensively because the layout is not known in advance:
  queue folders: ~/kinetic*/queue, ~/kinetic*/jobs, ~/*worker*/queue, ~/xeon-jobs/queue, any tools/xeon-jobs/queue under ~/kinetic*
  job files: *.md with "key: value" headers (status, id, title, finished_at), then a line with ---
  pause: a file named PAUSE or paused in the worker folder, or status.json with state "paused"
  log: the newest *.log in the worker folder, last 3 lines (lines that look like secrets are dropped)
Override with env KINETIC_QUEUE_DIR and KINETIC_LOG_FILE.
"""
import glob
import json
import os
import re
import subprocess
import time

HOME = os.path.expanduser("~")
SECRET = re.compile(r"(token|secret|passw|apikey|api_key|api-key|bearer|authorization|sk-[A-Za-z0-9]|ghp_|github_pat|AKIA|-----BEGIN)", re.I)


def clip(s, n):
    s = " ".join(str(s).split())
    return s if len(s) <= n else s[: n - 3] + "..."


def find_queue():
    env = os.environ.get("KINETIC_QUEUE_DIR", "")
    if env and os.path.isdir(env):
        return env
    pats = ["~/kinetic*/queue", "~/kinetic*/jobs", "~/*worker*/queue", "~/*worker*/jobs", "~/xeon-jobs/queue",
            "~/kinetic*/tools/xeon-jobs/queue", "~/kinetic*/*/queue", "~/*/queue"]
    best, best_n = "", 0
    for p in pats:
        for d in glob.glob(os.path.expanduser(p)):
            if not os.path.isdir(d):
                continue
            n = len(glob.glob(os.path.join(d, "*.md")))
            if n > best_n:
                best, best_n = d, n
        if best:
            return best
    return best


def parse(path):
    h = {}
    try:
        with open(path, "r", errors="replace") as f:
            for line in f:
                line = line.rstrip("\n")
                if line.strip() == "---":
                    break
                if ":" in line:
                    k, v = line.split(":", 1)
                    h[k.strip().lower()] = v.strip()
    except Exception:
        pass
    return h


def tail(path, n=3):
    try:
        with open(path, "rb") as f:
            f.seek(0, 2)
            size = f.tell()
            f.seek(max(0, size - 4000))
            lines = f.read().decode("utf-8", "replace").splitlines()
    except Exception:
        return []
    out = [clip(l, 70) for l in lines if l.strip() and not SECRET.search(l)]
    return out[-n:]


def worker_running():
    try:
        out = subprocess.run(["pgrep", "-af", "worker"], capture_output=True, text=True, timeout=5).stdout
        mine = [l for l in out.splitlines() if "kinetic_status" not in l and "xeon_card" not in l and "pgrep" not in l]
        return bool(mine)
    except Exception:
        return False


def main():
    today = time.strftime("%Y-%m-%d")
    q = find_queue()
    done = queued = 0
    cur = ""
    last = ""
    last_fin = ""
    for f in glob.glob(os.path.join(q, "*.md")) if q else []:
        h = parse(f)
        st = h.get("status", "").lower()
        jid = h.get("id", os.path.basename(f)[:-3])
        if st.startswith("done"):
            fin = h.get("finished_at", "")
            if not fin:
                try:
                    fin = time.strftime("%Y-%m-%d %H:%M:%S", time.localtime(os.path.getmtime(f)))
                except Exception:
                    fin = ""
            if fin.startswith(today):
                done += 1
            if fin > last_fin:
                last_fin = fin
                last = clip(jid + ": " + h.get("result", ""), 70)
        elif st in ("in-progress", "in_progress", "running", "active"):
            cur = clip(jid + " " + h.get("title", ""), 44)
        elif st in ("open", "queued", "pending", "todo", ""):
            queued += 1
    base = os.path.dirname(q) if q else HOME
    paused = any(os.path.exists(os.path.join(d, n)) for d in (base, q or base) for n in ("PAUSE", "paused", "PAUSED"))
    try:
        with open(os.path.join(base, "status.json")) as f:
            if str(json.load(f).get("state", "")).lower() == "paused":
                paused = True
    except Exception:
        pass
    logf = os.environ.get("KINETIC_LOG_FILE", "")
    if not logf:
        logs = glob.glob(os.path.join(base, "*.log")) + glob.glob(os.path.join(base, "logs", "*.log"))
        logs.sort(key=lambda p: os.path.getmtime(p) if os.path.exists(p) else 0)
        logf = logs[-1] if logs else ""
    running = bool(cur) or worker_running()
    if paused:
        state = "paused"
    elif cur:
        state = "running"
    elif running or q:
        state = "idle"
    else:
        state = "no data"
    note = "" if q else "worker queue folder not found"
    card = {"id": "xeon", "name": "Xeon", "online": True, "worker_state": state, "job": cur,
            "done_today": done if q else None, "queued": queued, "log": tail(logf) if logf else [],
            "last_result": last, "updated": time.strftime("%H:%M:%S"), "note": note}
    print(json.dumps(card))


if __name__ == "__main__":
    main()
