"""Generic coding job lane (stdlib only, Python 3.9 or newer).

A worker imports this and calls Lane.generic_turn() between its own jobs. The lane claims a job from the coding jobs
server, builds an isolated clone under ~/coding-jobs/work/<id>, asks the local model for edits, applies them, runs the
verify command in a sandbox with no network and no credentials, and posts the diff, files, verify output and summary back.
It never pushes anything, never touches the owner's checkouts, and never sees any environment secret.
"""
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import threading
import time
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cj_common import EM, has_secret, now, redact, safe_rel_path  # noqa: E402

FENCE = chr(96) * 3
HOME = os.path.expanduser("~")
ROOT = os.path.join(HOME, "coding-jobs")
MAX_ROUNDS = 3
MAX_FILE_BYTES = 200 * 1024
PROMPT_BUDGET = 26000  # characters, about 8 to 9 thousand tokens, fits a 16K context with room for the answer
SYSTEM = (
    "You are a careful senior engineer working inside a throwaway copy of a project. You write code only. "
    "Rules: keep the change as small as the task allows. Write plain text source files only, no binaries. "
    "Never write passwords, tokens, keys or any secret into a file. Never add code that contacts live systems, "
    "door controllers, printers or servers unless the task says to write that code, and never run it. "
    "Never use the long dash character anywhere, in code, comments or docs, use a comma or a period instead. "
    "Do not add third party or reference assets.\n\n"
    "Answer in exactly this format and nothing else.\n"
    "For a NEW file or a full rewrite:\n"
    "FILE: relative/path.ext\n" + FENCE + "\n<the complete file>\n" + FENCE + "\n\n"
    "For a small change to an EXISTING file use search and replace blocks (the SEARCH text must match the file exactly):\n"
    "FILE: relative/path.ext\n<<<<<<< SEARCH\n<exact existing lines>\n=======\n<new lines>\n>>>>>>> REPLACE\n\n"
    "To remove a file: DELETE: relative/path.ext\n"
    "Finish with one line: SUMMARY: <one or two plain sentences saying what you changed and why>\n"
)
VERIFY_BLOCK = re.compile(r"(^|[\s;&|(])(sudo|ssh|scp|sftp|curl|wget|nc|ncat|telnet|ftp|git\s+push|git\s+remote|Invoke-WebRequest|Invoke-RestMethod|iwr|irm|rm\s+-rf\s+/|launchctl|osascript|security\s)([\s;&|)]|$)", re.I)
SAFE_VERIFY = re.compile(r"^\s*(python3?\s+-m\s+(py_compile|unittest|pytest|compileall)\b|python3?\s+-c\s+|pytest\b|node\s+--check\b|npm\s+test\b|bash\s+-n\b|sh\s+-n\b|zsh\s+-n\b|ruff\b|shellcheck\b|pwsh\b.*\[System\.Management\.Automation\.Language\.Parser\]|test\s+-f\b|cargo\s+(check|test)\b)")


class Client:
    def __init__(self, server, machine):
        self.server = server.rstrip("/")
        self.machine = machine

    def call(self, method, path, body=None, timeout=60):
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(self.server + path, data=data, method=method, headers={"X-CJ-Client": "1", "Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return json.loads(r.read().decode("utf-8"))


def run(cmd, cwd=None, timeout=300, env=None, shell=False):
    e = {"PATH": os.environ.get("PATH", ""), "HOME": os.environ.get("HOME", ""), "GIT_TERMINAL_PROMPT": "0", "LANG": "en_US.UTF-8"}
    if env:
        e.update(env)
    return subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout, env=e, shell=shell)


def sandbox_prefix(workdir):
    """Returns (command prefix list, description). The verify command runs with no network and cannot read credentials."""
    sysname = platform.system()
    if sysname == "Darwin" and os.path.exists("/usr/bin/sandbox-exec"):
        deny_read = " ".join('(subpath "%s")' % (HOME + d) for d in ("/.claude", "/.ssh", "/.config/gh", "/.aws", "/.gnupg", "/.azure", "/.kube", "/.docker", "/Library/Keychains", "/Library/Application Support/Claude", "/coding-jobs/data", "/kinetic-status-server"))
        deny_read += " " + " ".join('(literal "%s")' % (HOME + d) for d in ("/.netrc", "/.git-credentials", "/.npmrc", "/.pypirc"))
        profile = (
            "(version 1)(allow default)(deny network*)"
            '(deny file-write* (require-all (require-not (subpath "%s")) (require-not (subpath "/private/tmp")) (require-not (subpath "/private/var/folders")) (require-not (subpath "/dev"))))'
            "(deny file-read* %s)" % (os.path.realpath(workdir), deny_read)
        )
        return ["/usr/bin/sandbox-exec", "-p", profile], "sandbox: no network, no credential folders, writes only inside the job folder"
    if sysname == "Linux" and shutil.which("unshare"):
        try:
            t = subprocess.run(["unshare", "-rn", "true"], capture_output=True, timeout=10)
            if t.returncode == 0:
                return ["unshare", "-rn", "--"], "sandbox: no network (user namespace)"
        except Exception:
            pass
    return None, "no sandbox available on this machine"


def run_verify(cmd, cwd, workdir, safe_only, timeout=600):
    """Returns (ok, output, note). Never runs a command the rules refuse."""
    if not cmd.strip():
        return None, "No verify command was given.", ""
    if VERIFY_BLOCK.search(cmd):
        return False, "Refused: the verify command uses a network, remote or system tool.", ""
    if safe_only and not SAFE_VERIFY.search(cmd):
        return False, "Refused: this project only allows syntax checks and unit tests as verify commands.", ""
    prefix, note = sandbox_prefix(workdir)
    if prefix is None and (safe_only or platform.system() == "Windows"):
        return False, "Refused: no sandbox on this machine, so the verify command was not run.", note
    fake_home = os.path.join(workdir, "home")
    os.makedirs(fake_home, exist_ok=True)
    env = {"HOME": fake_home, "TMPDIR": os.path.join(workdir, "tmp"), "PYTHONDONTWRITEBYTECODE": "1", "CI": "1"}
    os.makedirs(env["TMPDIR"], exist_ok=True)
    # Keep the tool locations the machine already has on PATH (python, node, cargo), nothing else from the environment.
    argv = ((prefix or []) + ["/bin/sh", "-c", cmd]) if platform.system() != "Windows" else ["cmd", "/c", cmd]
    try:
        full_env = {"PATH": os.environ.get("PATH", ""), "LANG": "en_US.UTF-8"}
        full_env.update(env)
        p = subprocess.run(argv, cwd=cwd, capture_output=True, text=True, timeout=timeout, env=full_env)
        out = (p.stdout or "") + (("\n" + p.stderr) if p.stderr else "")
        return p.returncode == 0, redact(out)[-12000:], note
    except subprocess.TimeoutExpired:
        return False, "Timed out after %d seconds." % timeout, note
    except Exception as e:
        return False, "Could not run: " + redact(str(e))[:300], note


# ---- model backends for standalone workers (the M1 and M5 workers pass their own completion function instead)
def ollama_backend(url, model, num_ctx=16384):
    def complete(system, user, max_tokens=4096):
        body = {"model": model, "prompt": system + "\n\n" + user, "stream": False, "options": {"num_ctx": num_ctx, "temperature": 0.2, "num_predict": max_tokens}}
        req = urllib.request.Request(url.rstrip("/") + "/api/generate", data=json.dumps(body).encode(), headers={"Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=3600) as r:
            d = json.loads(r.read().decode("utf-8"))
        return d.get("response", ""), d.get("done_reason", "")
    return complete


def openai_backend(url, model):
    def complete(system, user, max_tokens=4096):
        body = {"model": model, "messages": [{"role": "system", "content": system}, {"role": "user", "content": user}], "max_tokens": max_tokens, "temperature": 0.2}
        req = urllib.request.Request(url.rstrip("/") + "/chat/completions", data=json.dumps(body).encode(), headers={"Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=3600) as r:
            d = json.loads(r.read().decode("utf-8"))
        c = d["choices"][0]
        return c["message"].get("content") or "", c.get("finish_reason", "")
    return complete


# ---- parsing the model answer
FILE_HDR = re.compile(r"^\s*(?:#+\s*)?(?:\*\*)?(FILE|DELETE):\s*([^\s*`]+)(?:\*\*)?\s*$")
SR_RE = re.compile(r"<<<<<<<\s*SEARCH\s*\n(.*?)\n=======\s*\n(.*?)\n?>>>>>>>\s*REPLACE", re.S)


def parse_answer(text):
    """Returns (edits, summary). edit = (kind, path, data) with kind full, sr, delete."""
    text = text.replace("\r\n", "\n")
    summary = ""
    m = re.search(r"(?m)^\s*SUMMARY:\s*(.+(?:\n(?!\s*(?:FILE|DELETE):).+)*)", text)
    if m:
        summary = " ".join(m.group(1).split())[:600]
        text = text[: m.start()]
    lines = text.split("\n")
    idx = [(i, FILE_HDR.match(l)) for i, l in enumerate(lines)]
    idx = [(i, mm) for i, mm in idx if mm]
    edits = []
    for n, (i, mm) in enumerate(idx):
        end = idx[n + 1][0] if n + 1 < len(idx) else len(lines)
        body = "\n".join(lines[i + 1:end])
        kind, path = mm.group(1), mm.group(2).strip()
        if kind == "DELETE":
            edits.append(("delete", path, None))
            continue
        srs = SR_RE.findall(body)
        if srs:
            edits.append(("sr", path, srs))
            continue
        blocks = []
        cur, inside = [], False
        for l in body.split("\n"):
            if l.strip().startswith(FENCE):
                if inside:
                    blocks.append("\n".join(cur))
                    cur = []
                    inside = False
                else:
                    inside = True
                    cur = []
                continue
            if inside:
                cur.append(l)
        if inside and cur:
            blocks.append("\n".join(cur))
        if blocks:
            edits.append(("full", path, max(blocks, key=len).rstrip("\n") + "\n"))
        elif body.strip():
            edits.append(("full", path, body.strip("\n") + "\n"))
    return edits, summary


def apply_sr(old, srs):
    cur = old
    for search, rep in srs:
        if search in cur:
            cur = cur.replace(search, rep, 1)
            continue
        # tolerate trailing whitespace differences
        a = [l.rstrip() for l in cur.split("\n")]
        s = [l.rstrip() for l in search.split("\n")]
        pos = -1
        for i in range(len(a) - len(s) + 1):
            if a[i:i + len(s)] == s:
                pos = i
                break
        if pos < 0:
            return None, "a SEARCH block did not match the file: " + search.split("\n")[0][:80]
        cl = cur.split("\n")
        cur = "\n".join(cl[:pos] + rep.split("\n") + cl[pos + len(s):])
    return cur, ""


class Lane:
    def __init__(self, machine, server, complete, big=lambda: False, model=lambda: "", log=print, before_call=None, set_status=None, is_infra_error=None):
        self.c = Client(server, machine)
        self.machine = machine
        self.complete = complete
        self.big = big
        self.model = model
        self.log = log
        self.before_call = before_call
        self.set_status = set_status
        self.is_infra_error = is_infra_error or (lambda e: False)
        os.makedirs(ROOT + "/state", exist_ok=True)
        os.makedirs(ROOT + "/work", exist_ok=True)
        self.state_path = ROOT + "/state/lane-" + machine + ".json"

    # ---- round robin memory
    def last_lane(self):
        try:
            return json.load(open(self.state_path)).get("last", "")
        except Exception:
            return ""

    def remember(self, which):
        try:
            json.dump({"last": which, "at": now()}, open(self.state_path, "w"))
        except Exception:
            pass

    def note_kinetic(self):
        self.remember("kinetic")

    def projects_here(self, projects):
        ok = []
        for k, p in projects.items():
            if p.get("repo_url"):
                ok.append(k)
            elif p.get("local_path") and os.path.isdir(os.path.expanduser(p["local_path"]) + "/.git"):
                ok.append(k)
        return ok

    def claim(self):
        try:
            st = self.c.call("GET", "/api/state", timeout=15)
            r = self.c.call("POST", "/api/claim", {"machine": self.machine, "projects": self.projects_here(st.get("projects", {})), "big": bool(self.big()), "model": self.model(), "note": "polling"}, timeout=20)
        except Exception as e:
            self.log("coding jobs server not reachable: " + str(e)[:100])
            return None, None
        return r.get("job"), r.get("project") or {}

    def generic_turn(self, kinetic_waiting):
        """One generic job if it is the generic lane's turn. Returns True when a job ran."""
        if kinetic_waiting and self.last_lane() == "generic":
            return False
        job, proj = self.claim()
        if not job:
            return False
        self.remember("generic")
        self.run_job(job, proj)
        return True

    # ---- one job
    def run_job(self, job, proj):
        jid = job["id"]
        workdir = os.path.join(ROOT, "work", jid)
        shutil.rmtree(workdir, ignore_errors=True)
        os.makedirs(workdir, exist_ok=True)
        stop = {"flag": False}
        label = proj.get("label") or job["project"]
        if self.set_status:
            try:
                self.set_status(jid, job.get("title", ""), label)
            except Exception:
                pass
        notes = []
        beat = {"note": ""}

        def heartbeat():
            while not stop["flag"]:
                for _ in range(45):
                    if stop["flag"]:
                        return
                    time.sleep(1)
                try:
                    r = self.c.call("POST", "/api/jobs/" + jid + "/heartbeat", {"machine": self.machine, "note": beat["note"]}, timeout=15)
                    beat["note"] = ""
                    if r.get("stop"):
                        stop["flag"] = True
                except Exception:
                    pass

        threading.Thread(target=heartbeat, daemon=True).start()
        t0 = time.time()
        try:
            res = self.do_job(job, proj, workdir, notes, beat, stop)
            res["duration"] = int(time.time() - t0)
            res["machine"] = self.machine
            res["log"] = "\n".join(notes[-60:])
            if not stop["flag"] or res.get("ok"):
                self.c.call("POST", "/api/jobs/" + jid + "/result", res, timeout=120)
            self.log("%s result ok=%s verify=%s" % (jid, res.get("ok"), res.get("verify_ok")))
        except Exception as e:
            infra = self.is_infra_error(e)
            self.log("%s %s: %s" % (jid, "infra problem, released" if infra else "error", redact(str(e))[:200]))
            try:
                if infra:
                    self.c.call("POST", "/api/jobs/" + jid + "/release", {"machine": self.machine, "reason": "worker not able to run now", "uncounted": True}, timeout=20)
                else:
                    self.c.call("POST", "/api/jobs/" + jid + "/result", {"machine": self.machine, "ok": False, "error": redact(str(e))[:200], "log": "\n".join(notes[-40:])}, timeout=60)
            except Exception:
                pass
        finally:
            stop["flag"] = True
            shutil.rmtree(workdir, ignore_errors=True)
            if self.set_status:
                try:
                    self.set_status("", "", "")
                except Exception:
                    pass

    def git(self, repo, *a, timeout=300):
        return run(["git", "-C", repo, "-c", "user.name=Coding Jobs", "-c", "user.email=coding-jobs@users.noreply.github.com"] + list(a), timeout=timeout)

    def prepare_repo(self, job, proj, workdir):
        repo = os.path.join(workdir, "repo")
        url, lp = proj.get("repo_url", ""), os.path.expanduser(proj.get("local_path", "") or "")
        base = proj.get("base") or "main"
        if url or (lp and os.path.isdir(lp + "/.git")):
            src = lp if (lp and os.path.isdir(lp + "/.git")) else url
            args = ["git", "clone", "-q", "--no-hardlinks", src, repo] if src == lp else ["git", "clone", "-q", "--depth", "50", "--branch", base, src, repo]
            r = run(args, timeout=900)
            if r.returncode != 0 and src == lp:
                raise RuntimeError("clone failed: " + redact(r.stderr)[:200])
            if r.returncode != 0:
                r = run(["git", "clone", "-q", "--depth", "50", src, repo], timeout=900)
                if r.returncode != 0:
                    raise RuntimeError("clone failed: " + redact(r.stderr)[:200])
            if src == lp:
                self.git(repo, "checkout", "-q", base)
            self.git(repo, "remote", "remove", "origin")  # a worker can never push from here
            sha = self.git(repo, "rev-parse", "HEAD").stdout.strip()
            return repo, sha
        os.makedirs(repo, exist_ok=True)
        run(["git", "init", "-q", repo])
        return repo, ""

    def build_context(self, repo, job, budget):
        out = []
        ls = self.git(repo, "ls-files").stdout.split("\n")
        ls = [x for x in ls if x]
        out.append("## Files in the project (%d)\n%s" % (len(ls), "\n".join(ls[:250]) if ls else "(empty project, you are starting from scratch)"))
        used = len(out[0])
        want = [f for f in (job.get("files") or []) if f in ls]
        if not want:
            for pref in ("README.md", "readme.md", "README"):
                if pref in ls:
                    want.append(pref)
                    break
            small = [f for f in ls if f not in want and re.search(r"\.(py|js|ts|lua|ps1|sh|md|json|toml|rs|go|html|css|c|cpp|h)$", f)]
            for f in small[:6]:
                try:
                    if os.path.getsize(os.path.join(repo, f)) < 6000:
                        want.append(f)
                except OSError:
                    pass
        for f in want:
            try:
                txt = open(os.path.join(repo, f), encoding="utf-8", errors="replace").read()
            except Exception:
                continue
            if has_secret(txt):
                continue
            chunk = "\n### %s\n%s\n%s\n%s\n" % (f, FENCE, txt[:12000], FENCE)
            if used + len(chunk) > budget:
                continue
            out.append(chunk)
            used += len(chunk)
        return "\n".join(out)

    def do_job(self, job, proj, workdir, notes, beat, stop):
        jid = job["id"]

        def note(s):
            notes.append(now() + " " + redact(s)[:300])
            beat["note"] = s[:100]
            self.log(jid + " " + s[:120])

        note("preparing a clean copy for " + (proj.get("label") or job["project"]))
        repo, base_sha = self.prepare_repo(job, proj, workdir)
        if job.get("context"):
            ctx_extra = "\n## Notes pasted by the owner\n" + job["context"][:9000]
        else:
            ctx_extra = ""
        ctxt = self.build_context(repo, job, PROMPT_BUDGET - 4000 - len(ctx_extra)) + ctx_extra
        user = "## Task\n" + job["brief"][:6000] + "\n\n" + ctxt + "\n\nWrite the change now, in the required format."
        verify = (job.get("verify") or "").strip()
        summary, verify_ok, vout, rounds, last_err = "", None, "", 0, ""
        changed_now = []
        for rnd in range(1, MAX_ROUNDS + 1):
            rounds = rnd
            if stop["flag"]:
                return {"ok": False, "error": "cancelled", "final": True}
            if self.before_call:
                self.before_call()
            note("asking the model, round %d of %d" % (rnd, MAX_ROUNDS))
            out = self.complete(SYSTEM, user, 3500)
            reason = ""
            if isinstance(out, tuple):
                out, reason = out
            edits, s = parse_answer(out)
            if s:
                summary = s
            err = ""
            if reason in ("length", "loop"):
                err = "the answer was cut off, use smaller edits (search and replace blocks) or fewer files"
            elif not edits:
                err = "no FILE blocks were found, follow the format exactly"
            else:
                err = self.apply_edits(repo, edits)
            if err:
                note("round %d problem: %s" % (rnd, err))
                last_err = err
                self.reset_repo(repo, base_sha)
                user = user + "\n\n## Your previous answer was rejected\n" + err + "\nWrite the whole answer again in the required format."
                continue
            self.git(repo, "add", "-A")
            st = self.git(repo, "diff", "--cached", "--name-only").stdout.split()
            changed_now = st
            if not st:
                last_err = "the answer changed nothing"
                self.reset_repo(repo, base_sha)
                note("round %d problem: %s" % (rnd, last_err))
                user = user + "\n\n## Your previous answer was rejected\nIt changed nothing. Make the change the task asks for."
                continue
            problem = self.check_diff(repo)
            if problem:
                note("round %d problem: %s" % (rnd, problem))
                last_err = problem
                self.reset_repo(repo, base_sha)
                user = user + "\n\n## Your previous answer was rejected\n" + problem + "\nWrite the whole answer again."
                continue
            if not verify:
                verify_ok, vout = None, "No verify command was given, so nothing was run."
                break
            note("running the verify command")
            ok, vout, sb = run_verify(verify, repo, workdir, bool(proj.get("safe_verify_only")))
            if sb:
                vout = "[" + sb + "]\n" + vout
            verify_ok = ok
            note("verify " + ("passed" if ok else "failed"))
            if ok or vout.lstrip("[").find("Refused") >= 0 or "Refused:" in vout[:200]:
                break
            if rnd < MAX_ROUNDS:
                cur = []
                for f in changed_now[:5]:
                    try:
                        cur.append("### %s\n%s\n%s\n%s" % (f, FENCE, open(os.path.join(repo, f), encoding="utf-8", errors="replace").read()[:7000], FENCE))
                    except Exception:
                        pass
                user = (user.split("\n\n## Your previous answer was rejected")[0] + "\n\n## The files as they are now\n" + "\n".join(cur) +
                        "\n\n## The verify command failed\nCommand: " + verify + "\nOutput:\n" + vout[-3500:] +
                        "\n\nFix the problem with the smallest change. Use search and replace blocks or full files in the required format.")
        self.git(repo, "add", "-A")
        names = [x for x in self.git(repo, "diff", "--cached", "--name-only").stdout.split("\n") if x]
        if not names:
            return {"ok": False, "final": True, "error": last_err or "no change was produced", "rounds": rounds, "model": self.model()}
        patch = self.git(repo, "diff", "--cached", "--no-color").stdout
        stat = self.git(repo, "diff", "--cached", "--stat", "--no-color").stdout
        files = {}
        for n in names:
            fp = os.path.join(repo, n)
            if os.path.isfile(fp):
                try:
                    files[n] = open(fp, encoding="utf-8").read()
                except Exception:
                    pass
        return {"ok": True, "summary": summary or "The model did not write a summary.", "patch": patch, "files": files, "changed": names, "stat": stat,
                "verify_ok": verify_ok, "verify_output": vout, "base_sha": base_sha, "model": self.model(), "rounds": rounds}

    def reset_repo(self, repo, base_sha):
        if base_sha:
            self.git(repo, "reset", "-q", "--hard", "HEAD")
            self.git(repo, "clean", "-qfd")
            return
        for n in os.listdir(repo):
            if n != ".git":
                q = os.path.join(repo, n)
                shutil.rmtree(q, ignore_errors=True) if os.path.isdir(q) else os.remove(q)
        run(["git", "-C", repo, "rm", "-rfq", "--cached", "."])

    def apply_edits(self, repo, edits):
        if len(edits) > 12:
            return "too many files, keep the change to 12 files or fewer"
        for kind, path, data in edits:
            if not safe_rel_path(path):
                return "not an allowed path: " + path[:80]
            full = os.path.join(repo, path)
            if kind == "delete":
                if not os.path.isfile(full):
                    return "cannot delete a file that does not exist: " + path
                os.remove(full)
            elif kind == "full":
                if len(data.encode("utf-8")) > MAX_FILE_BYTES:
                    return "file too large: " + path
                os.makedirs(os.path.dirname(full) or repo, exist_ok=True)
                open(full, "w", encoding="utf-8").write(data)
            else:
                if not os.path.isfile(full):
                    return "search and replace needs an existing file, write a full file for new ones: " + path
                new, err = apply_sr(open(full, encoding="utf-8", errors="replace").read(), data)
                if new is None:
                    return err + " (" + path + ")"
                open(full, "w", encoding="utf-8").write(new)
        return ""

    def check_diff(self, repo):
        d = self.git(repo, "diff", "--cached", "--no-color", "--text").stdout
        added = "\n".join(l[1:] for l in d.split("\n") if l.startswith("+") and not l.startswith("+++"))
        if EM in added:
            return "the long dash character appears in added lines, never use it, write a comma or a period"
        if has_secret(added):
            return "added lines contain something that looks like a secret or key, remove it"
        if "Binary files" in d or "GIT binary patch" in d:
            return "binary files are not allowed"
        if len(d) > 1500000:
            return "the change is far too large"
        return ""



