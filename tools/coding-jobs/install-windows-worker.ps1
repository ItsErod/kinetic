# Installs a coding jobs worker on the Windows gaming PC. Hidden, background priority, no window, no focus steal. NOT YET TESTED.
# Usage (PowerShell, as the normal user): .\install-windows-worker.ps1 -Server http://100.86.236.115:8792 -Machine pc -Model qwen/qwen2.5-coder-14b
# Needs python 3 on PATH, git, and a local model server with an OpenAI compatible API (LM Studio at http://127.0.0.1:1234/v1) or Ollama.
param(
  [string]$Server = "http://100.86.236.115:8792",
  [string]$Machine = "pc",
  [string]$Model = "qwen/qwen2.5-coder-14b",
  [string]$Backend = "openai",
  [string]$Url = "http://127.0.0.1:1234/v1"
)
$ErrorActionPreference = "Stop"
$raw = "https://raw.githubusercontent.com/ItsErod/kinetic/coding-jobs/tools/coding-jobs"
$dst = Join-Path $env:USERPROFILE "coding-jobs\app"
New-Item -ItemType Directory -Force -Path $dst, (Join-Path $env:USERPROFILE "coding-jobs\work"), (Join-Path $env:USERPROFILE "coding-jobs\state") | Out-Null
foreach ($f in "cj_common.py", "cj_lane.py", "cj_worker.py") { Invoke-WebRequest -UseBasicParsing "$raw/$f" -OutFile (Join-Path $dst $f) }
$py = (Get-Command pythonw.exe -ErrorAction SilentlyContinue).Source
if (-not $py) { throw "pythonw.exe (Python 3) was not found on PATH" }
$arg = "$dst\cj_worker.py --machine $Machine --server $Server --backend $Backend --url $Url --model $Model"
$action = New-ScheduledTaskAction -Execute $py -Argument $arg
$trigger = New-ScheduledTaskTrigger -AtLogOn
$settings = New-ScheduledTaskSettingsSet -Hidden -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 99 -RestartInterval (New-TimeSpan -Minutes 1)
Register-ScheduledTask -TaskName "CodingJobsWorker" -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
Start-ScheduledTask -TaskName "CodingJobsWorker"
Start-Sleep -Seconds 3
# Below normal priority so Ethan's own apps always win.
Get-CimInstance Win32_Process -Filter "Name='pythonw.exe'" | Where-Object { $_.CommandLine -like "*cj_worker*" } | ForEach-Object { (Get-Process -Id $_.ProcessId).PriorityClass = "BelowNormal" }
Write-Output "coding jobs worker installed for $Machine, server $Server"

