# KINETIC pre-commit gate wrapper for the PC worker drivers (docs/kb/checks.md on the kb branch).
# Runs kinetic_gates.py precommit: headless Godot --check-only on every changed .gd file plus the neon lint on added lines.
# Exit 3 = the job fails (3, not 1, so a PowerShell parse error or crash, which exit 1, can never block a job by accident) and summary.txt (in -LogDir) carries the exact errors for the retry prompt. Any other problem with the
# tool itself (python missing, crash) exits 0 so a broken gate never stalls the workers, and is logged to gate-tool-errors.log.
# Hidden: no window, no mouse, no focus. Godot runs headless only, never the editor.
param([string]$Repo, [string]$LogDir)
$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$godot = $env:KINETIC_GODOT; if (-not $godot) { $godot = 'C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe' }
$py = (Get-Command python -EA 0).Source; if (-not $py) { $py = 'C:\Users\ethan\AppData\Local\Programs\Python\Python314\python.exe' }
function ToolErr($m) { "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $m" | Add-Content "$here\gate-tool-errors.log" }
if (-not (Test-Path $py) -or -not (Test-Path "$here\kinetic_gates.py")) { ToolErr 'python or kinetic_gates.py missing, gate skipped'; exit 0 }
$out = & $py "$here\kinetic_gates.py" precommit --repo $Repo --godot $godot --log-dir $LogDir 2>&1 | Out-String
$rc = $LASTEXITCODE
$out.TrimEnd()
if ($rc -eq 0) { exit 0 }
if ($rc -eq 1) { exit 3 }
ToolErr "kinetic_gates.py exited ${rc}: $($out.Trim() -replace '\s+', ' ')"; exit 0
