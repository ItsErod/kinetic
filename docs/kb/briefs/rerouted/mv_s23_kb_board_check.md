# Rerouted job mv_s23_kb_board_check

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/tools/check_job_board.ps1
Create godot/tools/check_job_board.ps1, a standalone PowerShell script that reads docs/kb/03-job-board.md (the parent of the godot folder, then docs\kb; if the file does not exist on this branch print 'JOB BOARD SKIP file not on this branch' and exit 0). It parses every markdown table row whose first cell looks like a job id (c##, s##, G###, G###b, M5###, D##). Report: total rows per section heading (the nearest preceding line that starts with ##), counts per status word (queued, in progress, done, merged, failed, skipped, dropped, blocked; match by the status cell starting with the word), duplicate job ids, and rows with an empty status. Print a compact table and a final line 'JOB BOARD OK n jobs' or 'JOB BOARD PROBLEMS k'. Exit 0 unless there are duplicate ids. The long dash must not appear in the output (replace it with a hyphen if found in the input). Test it by running it (this one time you may start powershell): powershell -NoProfile -ExecutionPolicy Bypass -File godot/tools/check_job_board.ps1

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Do not register input actions; read keys directly with InputEventKey (keycode) in _unhandled_input. Never use the em dash character. Guard everything so it works headless (null checks, no window needed).
