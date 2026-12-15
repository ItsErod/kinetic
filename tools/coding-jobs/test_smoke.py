#!/usr/bin/env python3
"""Smoke test with a fake model: starts the server on loopback, submits jobs, runs the lane, approves one."""
import json
import os
import subprocess
import sys
import tempfile
import threading
import time
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import cj_lane  # noqa: E402

PORT = 18792
SERVER = "http://127.0.0.1:%d" % PORT
tmp = tempfile.mkdtemp(prefix="cj-test-")
os.environ["HOME"] = tmp
cj_lane.HOME = tmp
cj_lane.ROOT = tmp + "/coding-jobs"


def call(method, path, body=None):
    req = urllib.request.Request(SERVER + path, data=json.dumps(body).encode() if body is not None else None, method=method, headers={"X-CJ-Client": "1", "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode())


srv = subprocess.Popen([sys.executable, HERE + "/cj_server.py", "--data", tmp + "/data", "--port", str(PORT), "--bind", "127.0.0.1", "--allow", "127.0.0.1"], env=dict(os.environ))
time.sleep(1.5)
fence = chr(96) * 3
answers = [
    # round 1 has a bug, round 2 fixes it with a search and replace block
    "FILE: hello.py\n" + fence + "\nprint('helo world')\n" + fence + "\nSUMMARY: Adds hello.py.\n",
    "FILE: hello.py\n<<<<<<< SEARCH\nprint('helo world')\n=======\nprint('hello world')\n>>>>>>> REPLACE\nSUMMARY: Adds hello.py that prints hello world.\n",
]
calls = []


def fake(system, user, max_tokens):
    calls.append(user)
    return answers[min(len(calls) - 1, len(answers) - 1)], "stop"


lane = cj_lane.Lane("m1", SERVER, fake, log=print)
try:
    r = call("POST", "/api/jobs", {"project": "", "new_project": "scratch", "brief": "Write hello.py that prints hello world.", "verify": "python3 hello.py | grep -q 'hello world'", "machines": ["m1"]})
    assert r.get("id") == "CJ0001", r
    assert lane.generic_turn(False), "lane did not run"
    j = call("GET", "/api/jobs/CJ0001")
    assert j["status"] == "review", j["status"]
    assert j["verify_ok"] is True, j.get("verify_output")
    assert "hello world" in j["patch"], j["patch"]
    assert len(calls) == 2, len(calls)
    print("job ok, rounds", j["result"]["rounds"], "changed", j["result"]["changed"])
    # alternation: kinetic waiting and last lane generic means generic must skip
    call("POST", "/api/jobs", {"project": "scratch", "brief": "Write bye.py that prints bye.", "verify": "", "machines": ["m1"]})
    calls.clear()
    answers[:] = ["FILE: bye.py\n" + fence + "\nprint('bye')\n" + fence + "\nSUMMARY: Adds bye.py.\n"]
    assert lane.last_lane() == "generic"
    assert not lane.generic_turn(True), "generic ran out of turn"
    lane.note_kinetic()
    assert lane.generic_turn(True), "generic did not run on its turn"
    print("alternation ok")
    # approve the first job: local branch only because scratch has no remote
    ap = call("POST", "/api/jobs/CJ0001/approve", {})
    print("approve", ap)
    assert ap["ok"], ap
    out = subprocess.run(["git", "-C", tmp + "/data/approve/scratch", "branch", "--list", "job/*"], capture_output=True, text=True).stdout
    assert "job/CJ0001" in out, out
    # secret and long dash refusal
    call("POST", "/api/jobs", {"project": "scratch", "brief": "x", "verify": "", "machines": ["m1"]})
    answers[:] = ["FILE: k.py\n" + fence + "\nTOKEN = 'ghp_" + "a" * 30 + "'\n" + fence + "\n"]
    lane.generic_turn(False)
    j3 = call("GET", "/api/jobs/CJ0003")
    print("secret job status", j3["status"], j3["note"])
    assert j3["status"] in ("failed", "queued"), j3["status"]
    # blocked verify
    call("POST", "/api/jobs", {"project": "scratch", "brief": "y", "verify": "curl http://example.com", "machines": ["m1"]})
    answers[:] = ["FILE: y.py\n" + fence + "\nprint(1)\n" + fence + "\n"]
    lane.generic_turn(False)
    lane.generic_turn(False)
    j4 = call("GET", "/api/jobs/CJ0004")
    print("blocked verify:", j4["status"], j4["verify_ok"], j4["verify_output"][:80])
    print("ALL OK")
finally:
    srv.terminate()

