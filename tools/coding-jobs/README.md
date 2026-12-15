# Coding jobs

A small private job system for the local coding workers. Ethan submits a job on a web page, a worker picks it up, writes the change in an isolated copy with a local model, runs the verify command, and sends the diff, files, verify output and a summary back to the page. Nothing is pushed or merged on its own.

The KINETIC queues keep working exactly as before. Each M1 and M5 worker now alternates: one KINETIC job, then one generic job when both are waiting.

## Where things live

| Part | Where |
| --- | --- |
| Server and page | M1, launchd job `dev.erod.coding-jobs`, http://100.86.236.115:8792/ (Tailscale IP only, allowlisted devices only) |
| Data | `~/coding-jobs/data` on the M1 (projects.json, jobs/<id>/job.json, patch.diff, verify.txt, log.txt, files/) |
| Worker lane | `~/coding-jobs/app/cj_lane.py`, imported by the M1 and M5 workers |
| Standalone worker | `cj_worker.py` for the Xeon and the gaming PC |
| Job folders | `~/coding-jobs/work/<id>` on the worker, deleted when the job ends |

## Using the page

Open http://100.86.236.115:8792/ from the M5, the PC or the iPhone (on Tailscale).

1. Pick a project, or "New project from scratch" and give it a name.
2. Write the brief, an optional verify command, optional files to look at, optional pasted context, which machines may take it, and the model size.
3. Submit. The queue list updates every 5 seconds. Click a job to see the diff, files, verify output and log.
4. Approve, Download patch, Download zip, Reject, Cancel or Run again.

Approve commits the patch to a branch named `job/<id>` in a clone the server owns. If the project has a repo URL and "pushes job branches" is on, it pushes only that branch (no force). If the project has a local folder on the M1, the branch is also added to that repo without touching its working tree. Projects with no remote stay local.

## Job format

JSON in `jobs/<id>/job.json`: id, project, title, brief, files (hint), verify, machines (allowed, empty means any), size (any, small, big), context, created, updated, status, attempts, claimed_by, result (base_sha, model, duration, changed, stat, rounds), verify_ok, branch, approval. Big files are stored beside it: patch.diff, verify.txt, summary.txt, log.txt, files/.

Status flow: queued, running, review, approved. Also rejected, cancelled, failed. A worker that goes silent for 25 minutes loses the job back to the queue (3 tries).

Projects are in `projects.json` (see projects.example.json): label, repo_url, local_path, base, remote, verify, safe_verify_only, machines, notes. Add one on the page with "Add or edit a project".

## API (workers pull, the page uses the same calls)

All calls need the header `X-CJ-Client: 1` on POST and a client address on the allowlist.

- GET /api/state, GET /api/jobs/<id>, GET /api/jobs/<id>/patch, GET /api/jobs/<id>/zip
- POST /api/jobs (submit), POST /api/projects
- POST /api/claim {machine, projects, big, model}
- POST /api/jobs/<id>/heartbeat, /result, /release
- POST /api/jobs/<id>/approve, /reject, /cancel, /requeue

## KINETIC adapter and alternation

The KINETIC queues (G*.md on the M1, M5*.md on the M5) are untouched. The workers call `Lane.generic_turn(kinetic_waiting)` before they pick their next KINETIC job. The lane remembers which kind ran last (`~/coding-jobs/state/lane-<machine>.json`). If KINETIC work is waiting and the last job was generic, the lane skips and the KINETIC job runs. If no KINETIC work is waiting, generic jobs run back to back. The KINETIC pause flags, the M5 battery pause and memory guard, the M5 model swap and the M1 model lane all still apply, because the generic job goes through the same worker loop and, on the M5, the worker's own `llm()` call.

## Safety

- Jobs only write code. The worker clones the repo into its own job folder, removes the git remote so nothing can be pushed from there, and never touches Ethan's own checkouts.
- Local models only. No paid APIs, no Claude Code.
- The model never sees environment variables or credential files. Only repo files, the brief, and pasted context.
- The verify command runs with a throwaway HOME, a minimal environment, and on macOS inside sandbox-exec: no network, no reads of the credential folders (.claude, .ssh, gh, aws, keychains and similar), writes only in the job folder. On Linux it uses a no-network user namespace when available. Where no sandbox exists the command is refused for work-script projects and on Windows.
- Verify commands that use ssh, scp, curl, wget, sudo, git push and similar are refused. Projects marked "work scripts" only allow syntax checks and unit tests (py_compile, pytest, unittest, node --check, bash -n, shellcheck, cargo check). Work scripts are never run against Protege, BioStar or printers.
- Logs, verify output and summaries are scrubbed for tokens and keys. A change whose added lines look like a secret is refused, as is any added line with the long dash character and any binary file.
- No force push, ever. Approve pushes only `job/<id>` and only for projects with a remote.
- The server answers only the allowlisted Tailscale addresses (M1, M5, gaming PC, iPhone, and the Xeon so it can pull jobs). POST needs a custom header and a same-origin check.

## Install

Server and code on the M1:

    git clone --branch coding-jobs https://github.com/ItsErod/kinetic.git ~/coding-jobs/repo
    ~/coding-jobs/repo/tools/coding-jobs/install-server-mac.sh 100.86.236.115,100.83.2.50,100.93.45.116,100.69.65.107,100.80.159.53

Hook the M1 and M5 workers (backs up the worker first, safe to run twice, restart the worker after):

    ~/coding-jobs/repo/tools/coding-jobs/install-app.sh
    python3 ~/coding-jobs/repo/tools/coding-jobs/patch_m1_worker.py     # on the M1
    python3 ~/coding-jobs/repo/tools/coding-jobs/patch_m5_worker.py     # on the M5
    launchctl kickstart -k gui/$(id -u)/dev.erod.kinetic-godot-worker   # M1
    launchctl kickstart -k gui/$(id -u)/dev.erod.kinetic-m5-worker      # M5

Xeon (needs Ollama and a model pulled first, paste into a terminal on the Xeon):

    curl -fsSL https://raw.githubusercontent.com/ItsErod/kinetic/coding-jobs/tools/coding-jobs/install-linux-worker.sh | bash -s -- http://100.86.236.115:8792 xeon qwen2.5-coder:7b

Gaming PC (PowerShell as the normal user, untested): `install-windows-worker.ps1`.

## Test

    python3 test_smoke.py

Runs the server on loopback with a fake model: submit, claim, verify retry, alternation, approve to a local branch, secret refusal and blocked verify.

## Limits

- Small local models write small changes well and large changes badly. Keep briefs tight and name the files.
- Verify commands that need the network (installing packages) fail in the sandbox on purpose.
- Windows worker path and the Xeon path are written but have not been run.

