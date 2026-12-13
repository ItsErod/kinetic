# KINETIC worker queue

Local AI workers (PC: gpt-oss:20b, Mac: qwen3:8b, both Codex CLI on Ollama) read this folder on the
`worker-queue` branch. One task per file. Workers never merge, never push to main and never tag.

## Task files

Path: `docs/worker-queue/T<number>-<slug>.md` (for example `T042-map-tests.md`). Workers take open
tasks in file-name order. A file is header lines (`key: value`), a line with three hyphens, then the prompt.

    id: T042
    title: Short plain title
    worker: pc | mac | any
    status: open
    crate: kinetic-protocol
    files: crates/kinetic-protocol/src/map.rs
    base:
    branch:
    claimed_by:
    started_at:
    finished_at:
    duration_s:
    attempts:
    commit:
    failure:
    result:
    ---
    Prompt for the model. Small, single file, exact names and code shapes.

Fields written by humans: id, title, worker, status (set `open`), crate, files, prompt.
Fields written by workers:

| field | meaning |
|---|---|
| status | open, in-progress-pc, in-progress-mac, done-awaiting-review, failed |
| branch | worker/<machine>/<id> |
| claimed_by | pc or mac (machine that last ran it) |
| started_at | ISO 8601 with offset, start of the latest attempt |
| finished_at | ISO 8601 with offset, end of the latest attempt (empty while running) |
| duration_s | seconds for the latest attempt |
| attempts | number of counted attempts (a pause for gaming does not count) |
| commit | short sha of the worker commit when done |
| failure | one line reason for the latest failed or abandoned attempt |
| result | one line summary of the latest outcome |

A failed attempt is retried once automatically (status goes back to open), after the second failure
status stays `failed`. Set status back to `open` (and clear attempts) to retry by hand.

Rules: `files` lists every path the task may change (space separated). Mac tasks stay in kinetic-protocol or
kinetic-sim. The Mac tests with `cargo test -p <crate>` and `cargo clippy -p <crate>`, the PC runs the whole
workspace. Visual and gameplay tasks (hub, tablet, loading screen) are allowed. No em dashes, never reference the NoAI-tagged SMG asset.

## Machine status

Path: `docs/worker-queue/status/<machine>.json` (`pc.json`, `mac.json`).

    {
      "machine": "mac",
      "state": "idle | working | paused | gaming | offline-check",
      "current_task": "T010" or null,
      "task_started_at": "2026-12-13T15:50:00-05:00" or null,
      "last_heartbeat": "2026-12-13T15:55:00-05:00",
      "model": "kinetic-coder (qwen3:8b, 32k ctx)",
      "tasks_done_today": 3,
      "can_push": true
    }

Written at task start, task end, every 5 minutes while working, and on state change or every 15 minutes
otherwise. offline-check means Ollama is not answering. The Mac pushes directly. The PC has no GitHub login
yet, so its commits reach GitHub only when a session exports them (lag can be hours); `can_push: false` marks that.

Optional header base: a git ref the task branches from instead of main, for example origin/anim-pass or worker/pc/T101 (a local branch from an earlier task). A task whose base does not exist yet is skipped until it does, so chunks can stack.
