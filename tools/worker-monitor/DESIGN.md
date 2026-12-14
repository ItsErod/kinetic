# KINETIC Worker Monitor: design note and contract

Owner: KINETIC Pipeline. Branch: worker-monitor. Folder: tools/worker-monitor/ only.
Status: contract v1 (Dec 14 2026). Both the Xeon (Rust core) and the M1 (UI) build against this file.
Neither builder machine can run the Windows build. First real launch is on the PC after the 6:45 PM release.

## What it is
A Windows tray app on Ethan's PC (Tauri 2, same stack as the Lark app). Clicking the tray icon toggles a compact
terminal-style window. It shows every KINETIC worker machine and lets Ethan control their queues by writing the
existing queue files and flags. It never commits, merges, pushes, runs the gate or edits gate files.

## Hard rules for every file
- No em dashes anywhere (code, comments, UI text). Use plain hyphens.
- Never read, print or copy passwords, tokens, keys or anything under C:\Users\ethan\.claude.
- Hidden and quiet: start in the tray, never steal focus, no console windows (every spawned process uses
  CREATE_NO_WINDOW), background priority, target under 80 MB RAM.
- Refresh about every 2 s while the window is visible. Remote machines every 6 s. When the window is hidden only the
  tray tooltip refreshes, every 15 s.
- Every collector must survive missing files, bad JSON and offline machines: return partial data, never panic.

## Folder layout and owners
| Path | Owner | Notes |
|---|---|---|
| DESIGN.md, config.example.json, ui/api.js, ui/mock/*.json, src-tauri/src/model.rs | KINETIC Pipeline | the contract, change only with a note here |
| ui/style.css | M1 GW01 | |
| ui/widgets.js | M1 GW02 | |
| ui/index.html | M1 GW03 | window shell |
| ui/grid.js | M1 GW04 | 2x2 grid view |
| ui/detail.js | M1 GW05 | split detail view |
| ui/app.js | M1 GW06 | poll loop, header, router |
| icons/tray.svg | M1 GW07 | source art for the tray icon |
| src-tauri/src/tray.rs | M1 GW08 | tray icon, menu, show/hide |
| src-tauri/Cargo.toml, build.rs, tauri.conf.json, capabilities/default.json, src/main.rs, src/config.rs, src/collect/mod.rs | Xeon xwm01 | scaffold and wiring |
| src-tauri/src/collect/pc.rs | Xeon xwm02 | PC lanes and PC hardware |
| src-tauri/src/collect/art.rs | Xeon xwm03 | Hunyuan, gallery, Strata, GPU flag, previews |
| src-tauri/src/collect/remote.rs | Xeon xwm04 | M1, M5, Xeon over ssh |
| src-tauri/src/control.rs | Xeon xwm05 | control actions |
| src-tauri/src/autostart.rs, icons/*.png, icons/*.ico, README.md | Xeon xwm06 | autostart, priority, integration review |

Only touch the files your job owns. If you need something from another file that does not exist yet, code against
the signatures below exactly.

## Data model (JSON the UI receives)
Rust types live in src-tauri/src/model.rs (serde, snake_case field names). JSON example: ui/mock/snapshot.json.

Snapshot
- updated: string, local time "YYYY-MM-DD HH:MM:SS"
- online_count: number, machines with state "online" or "busy"
- queued_total: number, sum of queued jobs over all machines
- machines: Machine[4], always in the order pc, m1, m5, xeon

Machine
- id: "pc" | "m1" | "m5" | "xeon"
- name: string ("PC", "M1 Pro", "M5 Pro", "Xeon")
- state: "online" | "busy" | "idle" | "paused" | "offline" | "stale"
- state_reason: string, short, shown under the name (for example "m5-disabled.flag set")
- current: Job or null, the job running now
- jobs: Job[], queue order, running jobs first, at most 50
- queued: number, total queued (can be more than jobs.length)
- hw: Hw
- log_tail: string[], last 6 log lines, newest last
- preview: Preview or null, small thumbnail

Job
- id: string, lane-unique id (for example "G1078", "rf_h08_weapon_display_variants", "xwm01_core_model")
- title: string
- kind: "MODEL" | "TEST" | "CODE" | "RENDER"
- lane: string, one of "claude", "astra", "astra-api", "pcedit", "hunyuan", "strata", "autobuild", "m1-godot", "m1-models", "xeon", "m5"
- state: "running" | "queued" | "paused" | "failed" | "done"
- progress: number 0..1 or null when unknown
- started_at: string or null
- can: { pause: bool, resume: bool, cancel: bool, up: bool, down: bool, start: bool }

Hw (null means unknown, the UI shows "--")
- cpu: number 0..100 or null
- gpu: number 0..100 or null
- vram_used_mb, vram_total_mb, ram_used_mb, ram_total_mb: number or null

Preview
- label: string, data_url: string ("data:image/png;base64,..." or "data:image/jpeg;base64,..."), updated: string
- The backend shrinks images: thumbnails at most 320 px wide, large previews at most 1280 px. Files over 4 MB are skipped.

Detail (returned by get_detail)
- machine: Machine
- log: string[], last 200 lines of the live log
- code: { path: string, text: string, is_diff: bool } or null, the code or diff being written (at most 400 lines)
- preview_large: Preview or null

ControlReq: { machine: string, lane: string, job_id: string, action: "pause" | "resume" | "cancel" | "up" | "down" | "start" }
ControlResult: { ok: bool, message: string }

Kind mapping: Hunyuan or Blender model jobs = MODEL; renders, stage-render, screenshots = RENDER;
gate, smoke, tests, Auto Build = TEST; everything else = CODE.

## Tauri commands (Rust side, Xeon)
- get_snapshot() -> Snapshot. Cached; recomputed at most every 1.5 s.
- get_detail(machine: String) -> Detail
- control(req: ControlReq) -> ControlResult
JS calls: invoke("get_snapshot"), invoke("get_detail", { machine: "pc" }), invoke("control", { req: {...} }).
tauri.conf.json sets app.withGlobalTauri = true so the UI uses window.__TAURI__.core.invoke (no bundler, no npm build).
The frontend is the static folder ../ui (build.frontendDist = "../ui").

Window: label "main", 960 x 600, decorations false, transparent false, skipTaskbar true, visible false at start,
focus false, resizable true, center true. The UI draws its own 1 px border and a drag strip (data-tauri-drag-region).

## Rust module signatures (exact)
- main.rs: builds the app, manages State(Mutex<Cache>), registers the 3 commands, calls tray::setup(app) and
  autostart::apply_priority() in setup, hides the window on close request instead of quitting.
- config.rs: pub struct Config (paths and hosts below, serde Deserialize with defaults); pub fn load() -> Config.
  Reads %APPDATA%\KineticWorkerMonitor\config.json, else built-in defaults equal to config.example.json.
- collect/mod.rs: pub mod pc; pub mod art; pub mod remote; pub struct Cache;
  pub fn snapshot(cfg: &Config, cache: &mut Cache) -> Snapshot; pub fn detail(cfg: &Config, machine: &str) -> Detail
- collect/pc.rs: pub fn collect_pc(cfg: &Config) -> Machine; pub fn detail_pc(cfg: &Config) -> Detail; pub fn pc_hw() -> Hw
- collect/art.rs: pub fn art_jobs(cfg: &Config) -> Vec<Job>; pub fn gpu_busy(cfg: &Config) -> Option<String>;
  pub fn latest_preview(cfg: &Config, max_w: u32) -> Option<Preview>; pub fn strata_progress(cfg: &Config) -> Option<(String, f32)>
- collect/remote.rs: pub fn collect_m1(cfg: &Config) -> Machine; pub fn collect_m5(cfg: &Config, m1_m5_away: bool) -> Machine;
  pub fn collect_xeon(cfg: &Config) -> Machine; pub fn detail_m1(cfg: &Config) -> Detail; pub fn detail_xeon(cfg: &Config) -> Detail;
  pub fn ssh(cfg: &Config, host: &str, script: &str, timeout_s: u64) -> Result<String, String>
  (C:\Windows\System32\OpenSSH\ssh.exe -o BatchMode=yes -o ConnectTimeout=5, CREATE_NO_WINDOW, one call per machine per cycle,
  one combined shell script that prints sections separated by lines "@@section"). collect_m1 also reports whether ~/m5-away.flag exists.
- control.rs: pub fn apply(cfg: &Config, req: &ControlReq) -> ControlResult
- tray.rs: pub fn setup(app: &tauri::App) -> tauri::Result<()>
- autostart.rs: pub fn apply_priority(); pub fn ensure_autostart(enabled: bool)

## Data sources (defaults in config.example.json; all PC paths are under C:\Users\ethan\kinetic-refs)
PC (machine "pc"):
- Claude lane: hub-logs\godot\claude\queue.txt (one job id per line, front = next), progress.log (timestamped lines,
  "<id> try N start" marks the running job), newest <id>.tryN.out.log for the log, newest <id>.tryN.diff for code.
- Astra lanes: hub-logs\godot\astra\queue.txt and progress.log (same format). Paid API lane spend is read only.
- PC edit lane: hub-logs\pcedit\status.json, for example {"state": "idle", "job": "", "model": "gpt-oss:20b", "at": "..."}.
- Auto Build: hub-logs\builds\status.json ({"state":"building","message":...,"version":...,"time":...}) and build.log. kind TEST.
- Hunyuan: hunyuan\jobs\<id>\status.json ({"id","status": queued|running|done|failed,"request":{"name",...},"started","error"}).
  The request contains large base64 views: parse with serde_json but never copy those strings into the snapshot.
- Gallery lanes: gallery\items.json, gallery\manifest.json, gallery\previews\ (newest image = preview candidate).
- Strata: the progress.log under hub-logs\strata\ (path in config; newest line with a percent or "n/m" gives progress).
- GPU lock: hub-logs\gpu-busy.flag (exists = GPU busy, its text says who holds it). Shown in the PC state_reason.
- Lane limit flags: hub-logs\godot\limits\<lane>.limit (exists = lane rate limited, show state_reason).
- Hardware: sysinfo crate for CPU and RAM, nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits.
M1 (machine "m1", host ethans-macbook-pro over Tailscale, user erod):
- ~/kinetic-godot-queue/status.json ({"state","job","model","backlog","at"}), G*.md jobs (header lines "key: value"
  then a line "---" then the body; keys id, title, file, priority, status, attempts, lane), lower priority runs first,
  status open = queued. ~/kinetic-worker-logs/godot/worker.log for the log, newest *.out.md for code.
- ~/godot-worker-disabled.flag = M1 paused. ~/m5-away.flag = M5 away.
- Hardware: top -l 1 -n 0 (CPU), sysctl hw.memsize and vm_stat (RAM). GPU null.
M5 (machine "m5"): offline in dispatch now. State "paused" when hub-logs\godot\m5-disabled.flag exists on the PC or
~/m5-away.flag exists on the M1, with that as state_reason. Never ssh to it in v1.
Xeon (machine "xeon", erod@kinetic-worker-a0e5.tailce0fe0.ts.net):
- ~/kinetic-xeon/status.json ({"host","time","running":[ids],"queued":n,"claude_limited":bool}), current.txt,
  inbox/*.job (order = oldest mtime first), running/, done/, failed/, logs/<id>.log and <id>.log.jsonl (Claude stream-json),
  worker.log. Hardware: /proc/stat, free -m, nvidia-smi.

## Control actions (control.rs), by lane. Never bypass the gate.
Before any write: copy the file to <file>.bak-wm (keep only the latest) and append one line to
hub-logs\godot\worker-monitor-actions.log ("time machine lane job action result").
- claude, astra (queue.txt): up/down swap with the neighbour line; start = move to the front; cancel = remove the line
  and append it to <lane>\cancelled-wm.txt; pause = remove the line and append it to <lane>\paused-wm.txt;
  resume = remove from paused-wm.txt and put it at the front. Running jobs: can.cancel and can.pause are false in v1.
- m1-godot (G*.md over ssh): pause sets status: paused; resume and start set status: open (start also sets priority: 0);
  cancel sets status: cancelled (never delete); up/down swap priority values with the neighbour in queue order.
  Machine-level pause: create or remove ~/godot-worker-disabled.flag.
- xeon (inbox/*.job): up/down swap mtimes with the neighbour (touch -d); start = mtime older than the oldest;
  pause = mv to ~/kinetic-xeon/held/; resume = mv back to inbox; cancel = mv to ~/kinetic-xeon/cancelled/.
- m5: no job actions in v1. Machine pause toggles hub-logs\godot\m5-disabled.flag on the PC.
- pcedit, hunyuan, strata, autobuild: read only in v1 (all can flags false).

## UI contract (JS, M1). Plain scripts, no modules, no frameworks, no npm.
Load order in index.html: api.js, widgets.js, grid.js, detail.js, app.js. Each file adds to window.WM.
- api.js (written): WM.api.getSnapshot() -> Promise<Snapshot>; WM.api.getDetail(id) -> Promise<Detail>;
  WM.api.control(req) -> Promise<ControlResult>. Without Tauri it serves ui/mock/*.json so the UI can be opened in a browser.
- widgets.js: WM.w.el(tag, cls, text) -> HTMLElement; WM.w.tag(kind) -> span.tag.tag-<kind lowercase>;
  WM.w.bar(progress) -> div.bar (indeterminate stripe when null); WM.w.meter(label, pct, text) -> div.meter;
  WM.w.hw(hw) -> div.hw with CPU, GPU, VRAM, RAM meters; WM.w.logLines(lines, n) -> pre.log;
  WM.w.thumb(preview, cls) -> img or div.thumb-empty; WM.w.stateDot(state) -> span.dot.dot-<state>
- grid.js: WM.grid.render(root, snapshot, onOpen) draws div.grid with 4 div.cell; clicking a cell calls onOpen(machine.id).
- detail.js: WM.detail.render(root, detail, ui, handlers) where ui = { tab: "log" | "code" } and
  handlers = { onControl(req), onBack(), onTab(name) }. Left: job list with buttons pause, resume, cancel, up, down,
  start (disabled when the job.can flag is false). Right: large preview, then tabs Live log and Code. Bottom: WM.w.hw bar.
- app.js: state { view: "grid" | "detail", machine, tab }, renders header (KINETIC WORKERS, "N/4 online", "Q queued",
  updated time) into #hdr and the view into #view; polls every 2000 ms with setTimeout (never setInterval), pauses while
  document.hidden; Escape returns to the grid; after a control call shows the message for 3 s and refreshes.
- Style: monospace (Cascadia Mono, Consolas, monospace), background #0b0c0e, panels #111317, 1 px borders #23262d,
  text #d7dade, dim #7c828c, red accent #e0303a, blue accent #2f7bff, green #3ccf6e for ok, amber #e5a33b for paused.
  Tag colours: MODEL blue, RENDER purple #9b6bff, TEST amber, CODE green. 12 px base font, compact spacing.


## macOS build (scope add, Ethan Dec 14 2026 5:41 PM)
Installed on the M5 only (Ethan's M5 Pro). The M1 still shows in the monitor as a worker but does not get the app.
The M5 builds it natively (cargo tauri build) and tests its own output.

Shell differences only; the core (model.rs, collect/*, control.rs) is shared:
- Menu bar icon, no Dock icon: src-tauri/Info.plist sets LSUIElement true, and tray_mac.rs calls
  app.set_activation_policy(tauri::ActivationPolicy::Accessory) in setup. The icon is a template image
  (icons/menubar-template.png, black on transparent, 36x36) so it follows light and dark menu bars.
- Left click on the menu bar icon toggles the main window and places it just under the icon (tray click position);
  never calls set_focus. Menu: "Show monitor", "Quit".
- Launch at login: autostart_mac.rs writes ~/Library/LaunchAgents/dev.erod.kinetic.workermonitor.plist
  (RunAtLoad true, ProcessType Background, LowPriorityIO true, Nice 10, program = the installed app binary with --hidden).
- Priority: autostart_mac::apply_priority() runs taskpolicy -b -p <own pid> once at start (background QoS). No extra crates.
- tauri.macos.conf.json overrides only: bundle targets ["app"], macOS minimumSystemVersion "12.0", window
  960 x 600 decorations false, skipTaskbar true, visible false, focus false.
- main.rs picks the shell with #[cfg(target_os = "macos")] tray_mac::setup and autostart_mac, else tray and autostart (Claude core job xwm07).
- Same UI files (ui/*) on both platforms. Reused as is: style.css (GW01), widgets.js meters and hw bar (GW02), index.html (GW03),
  grid.js (GW04), app.js (GW06). Mac jobs add ui/logpanel.js (live log panel with follow mode) and redo ui/detail.js.
- Collectors on a Mac (xwm07, Claude after 9:30 PM): local machine (the M5) through plain shell commands, M1 and Xeon over ssh
  BatchMode, PC over ssh BatchMode to the PC (needs OpenSSH Server on the PC, not installed yet) with a fallback to
  read-only PC status when ssh is not available. Control actions that edit PC queue files need that ssh.

### Mac job owners
| Path | Owner |
|---|---|
| src-tauri/src/tray_mac.rs | M5 M5W01 |
| src-tauri/Info.plist | M5 M5W02 |
| src-tauri/tauri.macos.conf.json | M5 M5W03 |
| ui/detail.js | M5 M5W04 (moved from M1 GW05) |
| ui/logpanel.js | M5 M5W05 |
| src-tauri/src/autostart_mac.rs | M5 M5W06 |
| icons/menubar-template.png | KINETIC Pipeline |
| main.rs cfg wiring, Cargo target deps, Mac collectors | Xeon xwm07 (Claude, after 9:30 PM) |

### Rust signatures (Mac shell)
- tray_mac.rs: pub fn setup(app: &tauri::App) -> tauri::Result<()>; pub fn set_tooltip(app: &tauri::AppHandle, text: &str)
- autostart_mac.rs: pub fn apply_priority(); pub fn ensure_autostart(enabled: bool)
- ui/logpanel.js: WM.logpanel.render(container, lines, opts) where opts = { follow: bool, max: number }; colours lines with
  "error", "fail" or "FAIL" red, "pass", "done" or "DONE" green, "limit" amber; keeps the scroll at the bottom when follow is true.
  detail.js uses WM.logpanel.render for the Live log tab when WM.logpanel exists, else WM.w.logLines.


## Transport v2 (KINETIC decision, Dec 14 2026 5:49 PM). Supersedes the ssh-to-M1 and ssh-to-PC parts above.
No OpenSSH Server on the PC and no Remote Login on the M1, ever. Do not add code that needs either.
- Hub: the existing tailnet hub on desktop-6mubulu, bots-proxy.py on 127.0.0.1:8787, published only by
  "tailscale serve" at https://desktop-6mubulu.tailce0fe0.ts.net (tailnet only, never Funnel).
  A new module tools/worker-monitor/hub/wm_hub.py adds routes under /wm/ . KINETIC Pipeline deploys it to
  C:\Users\ethan\kinetic-refs\pipeline\ with a small hook in bots-proxy.py, after review and never during a release.
- Xeon: still outbound ssh from the PC (works today). On the Mac the Xeon is read through the hub too.
- M1: no inbound connections. A small agent on the M1 (tools/worker-monitor/agents/wm_m1_agent.py, launchd every 5 s)
  POSTs its raw status bundle to the hub and pulls pending control actions for itself, applies them to its own G*.md
  headers and flags with the DESIGN.md control rules, and POSTs the results.
- M5 (Mac app host): reads itself with local shell commands. Everything else comes from the hub.

### Bundles (one format everywhere)
A bundle is plain text: sections that start with a line "@@<name>" (status, jobs, log, hw, flags, code, preview), exactly
the output format of the ssh section scripts in remote.rs. The Rust core parses bundles with the same functions whatever
the transport, so collectors are split into fetch (local files, ssh, or hub) and parse (shared).

### Hub routes (wm_hub.py)
- GET  /wm/bundle/pc     PC lanes as a bundle, built from the local files listed in "Data sources" (cached 2 s).
- GET  /wm/bundle/xeon   Xeon bundle via the PC's outbound ssh (cached 6 s).
- GET  /wm/bundle/m1     the newest bundle the M1 agent pushed, plus "@@age <seconds>" (stale after 60 s).
- POST /wm/bundle/m1     the M1 agent pushes its bundle (max 256 KB).
- POST /wm/control       body ControlReq. machine pc: applied on the PC with the same rules as control.rs (claude, astra
  queue.txt, m5-disabled.flag). machine xeon: applied over the PC's outbound ssh. machine m1: stored in the spool
  C:\Users\ethan\kinetic-refs\hub-logs\godot\wm-spool\m1\<time>-<rand>.json and answered {"ok": true, "message": "queued for m1"}.
- GET  /wm/actions/m1    the M1 agent takes its pending actions (moved to wm-spool\m1\taken\).
- POST /wm/results/m1    the M1 agent reports results; the hub logs them to worker-monitor-actions.log.
- GET  /wm/health        {"ok": true, "version": ...}, no auth, no data.
Every other /wm/ path returns 404. Never forward /wm/ to bots.erod.dev.

### Auth (every /wm/ route except health)
1. Tailnet only: the request must come from 127.0.0.1 (tailscale serve) and carry the Tailscale-User-Login header, and that
   login must be in the allowlist file. Requests without it get 403.
2. Per-device token, never copied between machines: each client (Windows app, Mac app, M1 agent) creates its own random
   token on first run in a local file outside the repo (Windows %APPDATA%\KineticWorkerMonitor\token, macOS
   ~/.kinetic-wm/token, mode 600) and sends it as "Authorization: Bearer <token>". The hub stores only SHA-256 hashes in
   C:\Users\ethan\.kinetic-wm\clients.json. An unknown hash is recorded as pending (with the device label from the
   X-WM-Client header and the Tailscale login) and gets 403 until it is approved on the PC by KINETIC Pipeline
   (tools/worker-monitor/hub/approve-client.ps1 flips pending to approved by hash prefix). Tokens are never printed or logged;
   logs show only the first 8 hex chars of the hash.
3. Rate limit 20 control requests per minute per client. Bodies over the size limits get 413.
4. Writes: only the queue files and flags in the control rules, through the same backup and action-log steps. Never git,
   never the gate, never godot/ files, never build or merge scripts.

### Shared control rules
tools/worker-monitor/tests/control-vectors.json holds input queue, action, expected queue cases. control.rs tests and
wm_hub.py tests (hub/test_wm_hub.py, python unittest) and the M1 agent tests all run the same vectors so the three
implementations cannot drift.

### Client transport by platform
| Data | Windows app on the PC | Mac app on the M5 |
|---|---|---|
| PC | local files | hub /wm/bundle/pc |
| M1 | hub on 127.0.0.1:8787 /wm/bundle/m1 | hub /wm/bundle/m1 |
| Xeon | outbound ssh | hub /wm/bundle/xeon |
| M5 | M5 status from bots status (read only) | local shell |
| Controls | pc local, xeon ssh, m1 hub | all through hub POST /wm/control |

### New and changed jobs (Claude on the Xeon, after the 9:30 PM reset)
- xwm04_collect_remote: fetch and parse split, M1 from the hub (no ssh to the M1), Xeon via ssh on Windows and hub on macOS.
- xwm05_control: m1 actions through hub POST /wm/control; on macOS every action goes through the hub; writes control-vectors.json tests.
- xwm07_mac_core: Mac collectors use the hub for PC, M1 and Xeon (no ssh to the PC).
- xwm08_hub: hub/wm_hub.py, hub/approve-client.ps1, hub/test_wm_hub.py, hub/DEPLOY.md (the exact hook lines for bots-proxy.py). Not deployed by the job.
- xwm09_m1_agent: agents/wm_m1_agent.py, agents/dev.erod.kinetic-wm-agent.plist template, agents/test_wm_m1_agent.py. Not installed by the job.
