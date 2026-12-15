# KINETIC Worker Monitor

Tray app (Windows) and menu bar app (macOS) that shows the four worker machines (PC, M1 Pro, M5 Pro, Xeon) in a 2x2
terminal-style grid, opens a machine into a job list with controls, and never takes focus.

## Layout
- core/        wm-core, pure Rust logic with tests (cargo test in this folder): job files, queue control rules,
               feed parsing, macOS and nvidia-smi parsers, local godot worker collector, control actions.
- src-tauri/   the Windows app (also compiles on macOS): collectors for the PC, the dashboard feed for the rest,
               PC lane controls (claude and astra queue.txt, m5 pause flag), tray, priority and autostart.
- mac-lite/    the macOS menu bar app (Tauri 2, LSUIElement, no Dock icon). Reads its own queue files locally and the
               dashboard feed for everything else. Controls work for the Mac it runs on.
- ui/          plain HTML, CSS and JavaScript shared by both apps (style.css, then polish.css).
- DESIGN.md    original contract. Transport is now the dashboard feed (/api/status), not ssh or the hub routes.

## Install
- macOS: run mac-lite/install.sh (uses cargo-tauri or npx). Installs /Applications/KINETIC Workers.app and a
  LaunchAgent (launch at login, background process type, nice 10).
- Windows: run install-windows.ps1 on the PC (hidden build, copies the exe to %LOCALAPPDATA%\KineticWorkerMonitor and starts it).

## Data sources
- Local machine: queue folder, status.json, worker log and pause flag (M1: ~/kinetic-godot-queue,
  ~/godot-worker-disabled.flag; M5: ~/kinetic-m5-worker/queue and STOPPED-BY-ETHAN).
- Everything else: /api/status of the dashboard hub (PC app: http://127.0.0.1:8787, Mac app: the tailnet name).

## Known limits
- Remote machines are read only (no hub control routes deployed yet).
- The Xeon shows up only through the dashboard feed; no ssh from the apps.
