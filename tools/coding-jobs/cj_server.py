#!/usr/bin/env python3
"""Coding jobs server: a small private job queue with a web page (stdlib only, Python 3.9 or newer).

Ethan submits a job on the page (project, brief, verify command, machines). Workers PULL jobs from here
(POST /api/claim), do the work in an isolated clone on their own machine with a local model, and post the
result back (POST /api/jobs/<id>/result). The page shows the diff, the files, the verify output and a summary.
Nothing is pushed or merged automatically. Approve commits the patch to a branch named job/<id> and pushes
only that branch, and only for projects that have a remote. No force push, ever.

Binds to this machine's Tailscale IP only and answers only the addresses in --allow.
"""
import argparse
import io
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
import zipfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cj_common import redact, now, now_ts, slug, safe_rel_path  # noqa: E402

LOCK = threading.RLock()
CGNAT = re.compile(r"\b(100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d+\.\d+)\b")
LEASE_SECONDS = 25 * 60
MAX_ATTEMPTS = 3
MACHINES = ["m1", "m5", "xeon", "pc"]
MACHINE_LABELS = {"m1": "M1 Pro", "m5": "M5 Pro", "xeon": "Xeon", "pc": "Gaming PC"}
PAGE_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "page.html")
ID_RE = re.compile(r"^CJ\d{4,6}$")
FINAL = ("approved", "rejected", "cancelled", "failed")


def tailscale_ip():
    for cmd in (["/sbin/ifconfig"], ["ip", "-4", "-o", "addr"], ["/Applications/Tailscale.app/Contents/MacOS/Tailscale", "ip", "-4"], ["tailscale", "ip", "-4"]):
        try:
            out = subprocess.run(cmd, capture_output=True, text=True, timeout=8).stdout
        except Exception:
            continue
        m = CGNAT.search(out)
        if m:
            return m.group(1)
    return ""


class Store:
    """Files on disk: projects.json, counter, jobs/<id>/job.json plus patch.diff, verify.txt, log.txt, files/."""

    def __init__(self, root):
        self.root = root
        self.jobs_dir = os.path.join(root, "jobs")
        os.makedirs(self.jobs_dir, exist_ok=True)
        self.seen = {}  # machine -> {at, note, job}
        self.projects_path = os.path.join(root, "projects.json")
        if not os.path.exists(self.projects_path):
            self.write_json(self.projects_path, {"projects": {}})

    @staticmethod
    def write_json(path, obj):
        tmp = path + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(obj, f, indent=1)
        os.replace(tmp, path)

    @staticmethod
    def read_json(path, default=None):
        try:
            with open(path, encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            return default

    def projects(self):
        return (self.read_json(self.projects_path, {}) or {}).get("projects", {})

    def save_projects(self, projects):
        self.write_json(self.projects_path, {"projects": projects})

    def next_id(self):
        p = os.path.join(self.root, "counter")
        try:
            n = int(open(p).read().strip())
        except Exception:
            n = 0
        n += 1
        with open(p, "w") as f:
            f.write(str(n))
        return "CJ%04d" % n

    def job_dir(self, jid):
        return os.path.join(self.jobs_dir, jid)

    def load(self, jid):
        if not ID_RE.match(jid or ""):
            return None
        return self.read_json(os.path.join(self.job_dir(jid), "job.json"))

    def save(self, job):
        job["updated"] = now()
        os.makedirs(self.job_dir(job["id"]), exist_ok=True)
        self.write_json(os.path.join(self.job_dir(job["id"]), "job.json"), job)

    def all_jobs(self):
        out = []
        for name in sorted(os.listdir(self.jobs_dir)):
            j = self.load(name)
            if j:
                out.append(j)
        return out

    def read_text(self, jid, name, limit=400000):
        try:
            with open(os.path.join(self.job_dir(jid), name), encoding="utf-8", errors="replace") as f:
                return f.read(limit)
        except Exception:
            return ""

    def write_text(self, jid, name, text):
        os.makedirs(self.job_dir(jid), exist_ok=True)
        with open(os.path.join(self.job_dir(jid), name), "w", encoding="utf-8") as f:
            f.write(text)

    def append_log(self, jid, line):
        os.makedirs(self.job_dir(jid), exist_ok=True)
        with open(os.path.join(self.job_dir(jid), "log.txt"), "a", encoding="utf-8") as f:
            f.write(now() + " " + redact(line)[:600] + "\n")


def clean_job_view(job):
    keep = ("id", "project", "title", "status", "machines", "size", "created", "updated", "claimed_by", "attempts", "verify_ok", "branch", "note")
    v = {k: job.get(k) for k in keep}
    return v


def reap(store):
    """Puts jobs whose worker went silent back in the queue."""
    t = now_ts()
    for j in store.all_jobs():
        if j.get("status") == "running" and j.get("lease_until", 0) < t:
            j["attempts"] = int(j.get("attempts", 0))
            if j["attempts"] >= MAX_ATTEMPTS:
                j["status"] = "failed"
                j["note"] = "worker went silent " + str(j["attempts"]) + " times"
            else:
                j["status"] = "queued"
                j["note"] = "requeued, " + str(j.get("claimed_by")) + " went silent"
            store.append_log(j["id"], "lease expired: " + j["note"])
            j["claimed_by"] = ""
            store.save(j)


def run(cmd, cwd=None, timeout=300, env=None):
    e = dict(os.environ)
    e["GIT_TERMINAL_PROMPT"] = "0"
    if env:
        e.update(env)
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout, env=e)


def approve_job(store, job, data_root):
    """Commits the job patch to branch job/<id> in a clone owned by this server and pushes only that branch (projects with a remote only)."""
    jid = job["id"]
    proj = store.projects().get(job["project"], {})
    patch = store.read_text(jid, "patch.diff", 5000000)
    if not patch.strip():
        return False, "this job has no patch to approve"
    branch = "job/" + jid
    repo_url = proj.get("repo_url", "")
    local_path = os.path.expanduser(proj.get("local_path", "") or "")
    work = os.path.join(data_root, "approve", slug(job["project"]))
    os.makedirs(os.path.dirname(work), exist_ok=True)
    if not os.path.isdir(os.path.join(work, ".git")):
        if repo_url:
            r = run(["git", "clone", "-q", repo_url, work], timeout=900)
        elif local_path and os.path.isdir(os.path.join(local_path, ".git")):
            r = run(["git", "clone", "-q", "--no-hardlinks", local_path, work], timeout=900)
        else:
            os.makedirs(work, exist_ok=True)
            r = run(["git", "init", "-q", work])
            if r.returncode == 0:
                r = run(["git", "-c", "user.name=Coding Jobs", "-c", "user.email=coding-jobs@users.noreply.github.com", "commit", "-q", "--allow-empty", "-m", "start of project"], cwd=work)
        if r.returncode != 0:
            return False, "could not prepare the repo: " + redact(r.stderr.strip())[:300]
    else:
        run(["git", "fetch", "-q", "origin"], cwd=work, timeout=600)
    base = job.get("result", {}).get("base_sha", "")
    if not base or run(["git", "cat-file", "-e", base + "^{commit}"], cwd=work).returncode != 0:
        base = ""
    start = base
    if not start:
        r = run(["git", "rev-parse", "--verify", "-q", "origin/" + proj.get("base", "main")], cwd=work)
        start = r.stdout.strip() if r.returncode == 0 else "HEAD"
    run(["git", "reset", "-q", "--hard"], cwd=work)
    run(["git", "clean", "-qfd"], cwd=work)
    if run(["git", "rev-parse", "--verify", "-q", "refs/heads/" + branch], cwd=work).returncode == 0:
        return False, "branch " + branch + " already exists here, nothing was changed"
    r = run(["git", "checkout", "-q", "-b", branch, start], cwd=work)
    if r.returncode != 0:
        return False, "could not create the branch: " + redact(r.stderr.strip())[:300]
    pf = os.path.join(store.job_dir(jid), "patch.diff")
    r = run(["git", "apply", "--index", pf], cwd=work)
    if r.returncode != 0:
        r = run(["git", "apply", "--index", "--3way", pf], cwd=work)
    if r.returncode != 0:
        run(["git", "checkout", "-q", "--detach"], cwd=work)
        run(["git", "branch", "-q", "-D", branch], cwd=work)
        return False, "the patch no longer applies cleanly: " + redact(r.stderr.strip())[:300]
    msg = "job " + jid + ": " + (job.get("title") or job["brief"][:60]) + "\n\nWritten by a local model on " + str(job.get("claimed_by")) + ", approved on the coding jobs page."
    r = run(["git", "-c", "user.name=Coding Jobs", "-c", "user.email=coding-jobs@users.noreply.github.com", "commit", "-q", "-m", msg], cwd=work)
    if r.returncode != 0:
        return False, "commit failed: " + redact(r.stderr.strip() or r.stdout.strip())[:300]
    sha = run(["git", "rev-parse", "--short", "HEAD"], cwd=work).stdout.strip()
    notes = ["committed " + sha + " on " + branch + " in " + work]
    if local_path and os.path.isdir(os.path.join(local_path, ".git")):
        # Put the branch into the real repo without touching its working tree or the branch Ethan has checked out.
        r = run(["git", "fetch", "-q", work, "refs/heads/" + branch + ":refs/heads/" + branch], cwd=local_path)
        notes.append("branch added to " + local_path if r.returncode == 0 else "could not add the branch to " + local_path)
    pushed = False
    if proj.get("remote") and repo_url:
        r = run(["git", "push", "-q", "origin", "refs/heads/" + branch + ":refs/heads/" + branch], cwd=work, timeout=600)
        if r.returncode == 0:
            pushed = True
            notes.append("pushed only " + branch + " to origin")
        else:
            notes.append("push failed, the commit is local only: " + redact(r.stderr.strip())[:200])
    else:
        notes.append("no remote for this project, local branch only")
    job["branch"] = branch
    job["approval"] = {"commit": sha, "pushed": pushed, "notes": notes, "at": now()}
    return True, "; ".join(notes)


class Handler(BaseHTTPRequestHandler):
    server_version = "CodingJobs/1"
    protocol_version = "HTTP/1.1"

    # set by main
    store = None
    allow = set()
    data_root = ""
    quiet = True

    def log_message(self, fmt, *a):
        if not self.quiet:
            sys.stderr.write("%s %s\n" % (now(), fmt % a))

    def _send(self, code, body, ctype="application/json", extra=None):
        if isinstance(body, (dict, list)):
            body = json.dumps(body).encode("utf-8")
        elif isinstance(body, str):
            body = body.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Content-Security-Policy", "default-src 'self'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; frame-ancestors 'none'")
        for k, v in (extra or {}).items():
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(body)

    def _allowed(self):
        if self.client_address[0] in self.allow:
            return True
        self._send(403, {"error": "not allowed"})
        return False

    def _body(self):
        n = int(self.headers.get("Content-Length") or 0)
        if n > 40 * 1024 * 1024:
            raise ValueError("body too large")
        raw = self.rfile.read(n) if n else b""
        return json.loads(raw.decode("utf-8")) if raw else {}

    def do_GET(self):
        if not self._allowed():
            return
        u = urlparse(self.path)
        path = u.path
        try:
            if path in ("/", "/index.html"):
                with open(PAGE_PATH, "rb") as f:
                    return self._send(200, f.read(), "text/html; charset=utf-8")
            if path == "/api/state":
                return self._send(200, self.state())
            m = re.match(r"^/api/jobs/(CJ\d+)$", path)
            if m:
                return self._send(200, self.job_full(m.group(1)))
            m = re.match(r"^/api/jobs/(CJ\d+)/(patch|zip)$", path)
            if m:
                return self.download(m.group(1), m.group(2))
            return self._send(404, {"error": "not found"})
        except Exception as e:
            return self._send(500, {"error": redact(str(e))[:300]})

    def do_POST(self):
        if not self._allowed():
            return
        if self.headers.get("X-CJ-Client") != "1":
            return self._send(403, {"error": "missing client header"})
        origin = self.headers.get("Origin")
        if origin and urlparse(origin).netloc != self.headers.get("Host"):
            return self._send(403, {"error": "cross origin"})
        path = urlparse(self.path).path
        try:
            data = self._body()
            with LOCK:
                return self.route_post(path, data)
        except Exception as e:
            return self._send(500, {"error": redact(str(e))[:300]})

    # ---- reads
    def state(self):
        with LOCK:
            reap(self.store)
            jobs = [clean_job_view(j) for j in self.store.all_jobs()]
            jobs.reverse()
            projects = self.store.projects()
            seen = {}
            for k, v in self.store.seen.items():
                seen[k] = dict(v)
                seen[k]["label"] = MACHINE_LABELS.get(k, k)
            return {"now": now(), "jobs": jobs[:200], "projects": projects, "machines": seen, "machine_names": MACHINE_LABELS}

    def job_full(self, jid):
        with LOCK:
            j = self.store.load(jid)
            if not j:
                return {"error": "no such job"}
            j = dict(j)
            j["patch"] = self.store.read_text(jid, "patch.diff", 600000)
            j["verify_output"] = self.store.read_text(jid, "verify.txt", 60000)
            j["log"] = self.store.read_text(jid, "log.txt", 60000)
            j["summary"] = self.store.read_text(jid, "summary.txt", 20000)
            return j

    def download(self, jid, kind):
        with LOCK:
            j = self.store.load(jid)
            if not j:
                return self._send(404, {"error": "no such job"})
            if kind == "patch":
                return self._send(200, self.store.read_text(jid, "patch.diff", 5000000), "text/x-diff; charset=utf-8", {"Content-Disposition": 'attachment; filename="' + jid + '.patch"'})
            buf = io.BytesIO()
            fdir = os.path.join(self.store.job_dir(jid), "files")
            with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
                for root, _, names in os.walk(fdir):
                    for n in names:
                        full = os.path.join(root, n)
                        z.write(full, os.path.relpath(full, fdir))
                z.writestr("JOB.txt", "job " + jid + " for " + j["project"] + "\n\n" + j["brief"] + "\n")
            return self._send(200, buf.getvalue(), "application/zip", {"Content-Disposition": 'attachment; filename="' + jid + '.zip"'})

    # ---- writes
    def route_post(self, path, d):
        st = self.store
        if path == "/api/jobs":
            return self._send(200, self.submit(d))
        if path == "/api/projects":
            return self._send(200, self.save_project(d))
        if path == "/api/claim":
            return self._send(200, self.claim(d))
        m = re.match(r"^/api/jobs/(CJ\d+)/(heartbeat|result|release|approve|reject|cancel|requeue)$", path)
        if not m:
            return self._send(404, {"error": "not found"})
        jid, action = m.group(1), m.group(2)
        job = st.load(jid)
        if not job:
            return self._send(404, {"error": "no such job"})
        if action == "heartbeat":
            return self._send(200, self.heartbeat(job, d))
        if action == "result":
            return self._send(200, self.result(job, d))
        if action == "release":
            if job["status"] == "running":
                job["status"] = "queued"
                job["claimed_by"] = ""
                job["attempts"] = max(0, int(job.get("attempts", 1)) - 1) if d.get("uncounted") else int(job.get("attempts", 0))
                job["note"] = "released: " + redact(str(d.get("reason", "")))[:120]
                st.append_log(jid, "released by " + str(d.get("machine")) + ": " + str(d.get("reason", "")))
                st.save(job)
            return self._send(200, {"ok": True})
        if action == "approve":
            if job["status"] != "review":
                return self._send(409, {"error": "only a job in review can be approved"})
            ok, msg = approve_job(st, job, self.data_root)
            if ok:
                job["status"] = "approved"
            st.append_log(jid, ("approved: " if ok else "approve failed: ") + msg)
            st.save(job)
            return self._send(200 if ok else 409, {"ok": ok, "message": msg})
        if action == "reject":
            if job["status"] in ("review", "failed", "queued"):
                job["status"] = "rejected"
                job["note"] = redact(str(d.get("reason", "")))[:200]
                st.append_log(jid, "rejected")
                st.save(job)
            return self._send(200, {"ok": True})
        if action == "cancel":
            if job["status"] in ("queued", "running"):
                job["status"] = "cancelled"
                job["claimed_by"] = ""
                st.append_log(jid, "cancelled")
                st.save(job)
            return self._send(200, {"ok": True})
        if action == "requeue":
            if job["status"] in ("failed", "rejected", "cancelled", "review"):
                job["status"] = "queued"
                job["attempts"] = 0
                job["claimed_by"] = ""
                job["note"] = "requeued from the page"
                st.append_log(jid, "requeued from the page")
                st.save(job)
            return self._send(200, {"ok": True})

    def submit(self, d):
        st = self.store
        projects = st.projects()
        name = str(d.get("project", "")).strip()
        brief = str(d.get("brief", "")).strip()
        if not brief:
            return {"error": "write a brief first"}
        if d.get("new_project"):
            pname = slug(str(d["new_project"]))
            if pname not in projects:
                projects[pname] = {"label": str(d["new_project"]).strip()[:60], "repo_url": "", "local_path": "", "base": "main", "remote": False,
                                   "verify": "", "safe_verify_only": False, "machines": [], "notes": "new project, starts empty"}
                st.save_projects(projects)
            name = pname
        if name not in projects:
            return {"error": "unknown project"}
        machines = [m for m in (d.get("machines") or []) if m in MACHINES]
        allowed = projects[name].get("machines") or []
        if allowed:
            machines = [m for m in machines if m in allowed] or list(allowed)
        files = [f.strip() for f in (d.get("files") or []) if f.strip()][:20]
        files = [f for f in files if safe_rel_path(f)]
        verify = str(d.get("verify", "")).strip() or projects[name].get("verify", "")
        jid = st.next_id()
        job = {"id": jid, "project": name, "title": brief.split("\n")[0][:80], "brief": brief[:20000], "files": files,
               "verify": verify[:1000], "machines": machines, "size": d.get("size") if d.get("size") in ("any", "small", "big") else "any",
               "context": str(d.get("context", ""))[:60000], "created": now(), "status": "queued", "attempts": 0, "claimed_by": "", "note": ""}
        st.save(job)
        st.append_log(jid, "submitted")
        return {"ok": True, "id": jid}

    def save_project(self, d):
        st = self.store
        label = str(d.get("label", "")).strip()
        if not label:
            return {"error": "give the project a name"}
        key = slug(label)
        repo = str(d.get("repo", "")).strip()
        url = repo if re.match(r"^(https://|git@|ssh://)", repo) else ""
        lp = repo if repo and not url else ""
        projects = st.projects()
        old = projects.get(key, {})
        projects[key] = {"label": label[:60], "repo_url": url, "local_path": lp, "base": str(d.get("base") or old.get("base") or "main")[:60],
                         "remote": bool(d.get("remote")) and bool(url), "verify": str(d.get("verify", ""))[:500],
                         "safe_verify_only": bool(d.get("safe_verify_only")), "machines": [m for m in (d.get("machines") or []) if m in MACHINES],
                         "notes": str(d.get("notes", ""))[:300]}
        st.save_projects(projects)
        return {"ok": True, "key": key}

    def claim(self, d):
        st = self.store
        machine = str(d.get("machine", ""))
        if machine not in MACHINES:
            return {"error": "unknown machine"}
        reap(st)
        st.seen[machine] = {"at": now(), "at_ts": now_ts(), "note": str(d.get("note", ""))[:80], "job": "", "model": str(d.get("model", ""))[:60]}
        can = set(d.get("projects") or [])
        big = bool(d.get("big"))
        projects = st.projects()
        for j in st.all_jobs():
            if j["status"] != "queued":
                continue
            if j["machines"] and machine not in j["machines"]:
                continue
            if j["size"] == "big" and not big:
                continue
            p = projects.get(j["project"], {})
            needs_repo = bool(p.get("repo_url") or p.get("local_path"))
            if needs_repo and j["project"] not in can:
                continue
            j["status"] = "running"
            j["claimed_by"] = machine
            j["attempts"] = int(j.get("attempts", 0)) + 1
            j["lease_until"] = now_ts() + LEASE_SECONDS
            j["started"] = now()
            j["note"] = ""
            st.save(j)
            st.seen[machine]["job"] = j["id"]
            st.append_log(j["id"], "claimed by " + machine + " (attempt " + str(j["attempts"]) + ")")
            return {"job": {k: j.get(k) for k in ("id", "project", "title", "brief", "files", "verify", "context", "size", "attempts")}, "project": p}
        return {"job": None}

    def heartbeat(self, job, d):
        if job["status"] != "running" or job.get("claimed_by") != d.get("machine"):
            return {"ok": False, "stop": True}
        job["lease_until"] = now_ts() + LEASE_SECONDS
        line = str(d.get("note", ""))
        if line:
            job["note"] = redact(line)[:120]
        self.store.save(job)
        m = d.get("machine")
        if m in self.store.seen:
            self.store.seen[m].update({"at": now(), "at_ts": now_ts(), "job": job["id"]})
        return {"ok": True}

    def result(self, job, d):
        st = self.store
        jid = job["id"]
        if job["status"] != "running" or job.get("claimed_by") != d.get("machine"):
            return {"ok": False, "error": "this job is not running on that machine"}
        patch = str(d.get("patch", ""))
        st.write_text(jid, "patch.diff", patch)
        st.write_text(jid, "verify.txt", redact(str(d.get("verify_output", ""))))
        st.write_text(jid, "summary.txt", redact(str(d.get("summary", ""))))
        if d.get("log"):
            os.makedirs(st.job_dir(jid), exist_ok=True)
            with open(os.path.join(st.job_dir(jid), "log.txt"), "a", encoding="utf-8") as lf:
                for line in str(d["log"]).splitlines()[-200:]:
                    lf.write(redact(line)[:600] + "\n")
        fdir = os.path.join(st.job_dir(jid), "files")
        shutil.rmtree(fdir, ignore_errors=True)
        total = 0
        for rel, content in (d.get("files") or {}).items():
            if not safe_rel_path(rel) or not isinstance(content, str):
                continue
            total += len(content)
            if total > 3000000:
                break
            dest = os.path.join(fdir, rel)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            with open(dest, "w", encoding="utf-8") as f:
                f.write(content)
        res = {"base_sha": str(d.get("base_sha", ""))[:60], "model": str(d.get("model", ""))[:60], "duration": d.get("duration"),
               "changed": [str(x)[:200] for x in (d.get("changed") or [])][:60], "stat": str(d.get("stat", ""))[:2000], "rounds": d.get("rounds")}
        job["result"] = res
        job["verify_ok"] = d.get("verify_ok")
        job["lease_until"] = 0
        if d.get("ok"):
            job["status"] = "review"
            job["note"] = "ready to review" if d.get("verify_ok") in (True, None) else "ready to review, verify failed"
        else:
            job["status"] = "failed" if int(job.get("attempts", 1)) >= MAX_ATTEMPTS or d.get("final") else "queued"
            job["note"] = redact(str(d.get("error", "failed")))[:160]
            job["claimed_by"] = ""
        st.append_log(jid, "result from " + str(d.get("machine")) + ": " + ("ok" if d.get("ok") else "failed: " + str(d.get("error", ""))[:160]))
        st.save(job)
        if d.get("machine") in st.seen:
            st.seen[d["machine"]]["job"] = ""
        return {"ok": True, "status": job["status"]}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--data", default=os.path.expanduser("~/coding-jobs/data"))
    ap.add_argument("--port", type=int, default=8792)
    ap.add_argument("--bind", default="", help="address to bind, default this machine's Tailscale IP")
    ap.add_argument("--allow", required=True, help="comma separated client IPs that may connect")
    ap.add_argument("--verbose", action="store_true")
    a = ap.parse_args()
    bind = a.bind or tailscale_ip()
    if not bind:
        print("no Tailscale address found, not starting", file=sys.stderr)
        sys.exit(2)
    Handler.store = Store(a.data)
    Handler.allow = set(x.strip() for x in a.allow.split(",") if x.strip())
    Handler.data_root = a.data
    Handler.quiet = not a.verbose
    srv = ThreadingHTTPServer((bind, a.port), Handler)
    print(now() + " coding jobs server on http://%s:%d allow=%s" % (bind, a.port, sorted(Handler.allow)), flush=True)
    srv.serve_forever()


if __name__ == "__main__":
    main()


