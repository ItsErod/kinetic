# Rerouted job mv_s22_perf_pusher

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/tools/perf_pusher.ps1
Create godot/tools/perf_pusher.ps1, a standalone PowerShell script that uploads frame time reports. The game writes JSON reports to %APPDATA%\Godot\app_userdata\KINETIC\perf\*.json (one file per session, keys include version, avg_ms, p95_ms, p99_ms, low1_ms, hitches, frames, scene). Parameters: [string]$Folder = (Join-Path $env:APPDATA 'Godot\app_userdata\KINETIC\perf'), [switch]$DryRun, [int]$Max = 30.
- Endpoint only from the environment variable KINETIC_PERF_URL and optional bearer token from KINETIC_PERF_TOKEN. Never write a URL or token into the file. If the URL is empty print 'PERF PUSH SKIP no url set' and exit 0.
- For each *.json that has no matching *.uploaded marker file (oldest first, at most $Max): POST the file content as application/json with Invoke-RestMethod (-TimeoutSec 20, bearer header only when a token is set). On success create <name>.uploaded and print 'pushed <name>'; on failure print 'failed <name>: <short reason>'. Skip files that are not valid JSON (ConvertFrom-Json in try/catch) and print 'bad json <name>'.
- With -DryRun send nothing. Final line: 'PERF PUSH DONE sent=N failed=M skipped=K'.
- Test with a temp folder under $env:TEMP containing one fake report, -DryRun (this one time you may start powershell to run it), then delete the temp folder.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Do not register input actions; read keys directly with InputEventKey (keycode) in _unhandled_input. Never use the em dash character. Guard everything so it works headless (null checks, no window needed).
