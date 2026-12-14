# Rerouted job mv_s21_feedback_pusher

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/tools/feedback_pusher.ps1
Create godot/tools/feedback_pusher.ps1, a standalone PowerShell script that uploads F9 feedback captures from the game's user data folder. The game writes each capture as a folder %APPDATA%\Godot\app_userdata\KINETIC\feedback\<timestamp>\ containing shot.png and state.json. Parameters: [string]$Folder = (Join-Path $env:APPDATA 'Godot\app_userdata\KINETIC\feedback'), [switch]$DryRun, [int]$Max = 20.
- The endpoint URL comes ONLY from the environment variable KINETIC_FEEDBACK_URL and the optional bearer token from KINETIC_FEEDBACK_TOKEN. Never write a URL or a token into the file. If KINETIC_FEEDBACK_URL is empty print 'FEEDBACK PUSH SKIP no url set' and exit 0.
- For each subfolder that has no uploaded.flag file (oldest first, at most $Max): read state.json, build a multipart form with the fields id (the folder name), version (from state.json if present), state (the JSON text) and the file shot (shot.png), POST it with Invoke-RestMethod (use -Headers @{Authorization = 'Bearer ' + token} only when a token is set, -TimeoutSec 30). On success write uploaded.flag containing the date and print 'pushed <id>'. On failure print 'failed <id>: <short reason>' and continue.
- With -DryRun do not send anything, print what would be sent. Print a final line 'FEEDBACK PUSH DONE sent=N failed=M skipped=K' and exit 0 unless the folder is unreadable.
- Test: create a temp folder under $env:TEMP with one fake capture folder (a 1 pixel png written from a base64 string and a state.json), run the script with -DryRun -Folder that temp folder (this one time you may start powershell to run it), check the output, then delete the temp folder.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Do not register input actions; read keys directly with InputEventKey (keycode) in _unhandled_input. Never use the em dash character. Guard everything so it works headless (null checks, no window needed).
