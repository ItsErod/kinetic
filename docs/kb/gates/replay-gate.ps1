# KINETIC replay gate (check C24, KINETIC Pipeline, Dec 14 2026, approved by Ethan 11:52 AM ET).
# Plays a real scripted session (godot/tests/replay/session01.json, about 75 s) in a built KINETIC EXE before it publishes.
# Hidden: private Windows desktop (hidden-desktop.ps1 KDesk), --audio-driver Dummy, --quiet plus --replay (no mouse capture,
# no focus), BelowNormal priority, never the editor. Fails on: SCRIPT ERROR or Parse Error in the log, crash or non-zero exit,
# hang (timeout), stuck player (no movement for 5 s while moving inputs are held). Median FPS under 60 is a warning only
# (Ethan, Dec 14 12:23 PM ET). The GPU lock is still taken when free (never cutting a Strata job) so the FPS number is clean. Skips (state "skipped") while gaming.flag is set or free RAM is under 10 GB.
# Writes OutDir\gate.json, gate.txt, game.log, replay.json and 4 PNG shots. Prints one line: GATE <state> <summary>.
param(
  [Parameter(Mandatory = $true)][string]$Exe,
  [Parameter(Mandatory = $true)][string]$ReplayFile,
  [Parameter(Mandatory = $true)][string]$OutDir,
  [string]$ProjectPath = '',
  [switch]$InjectError,
  [int]$TimeoutSec = 170,
  [double]$MinFps = 60,
  [double]$RamFloorGB = 10,
  [int]$GpuWaitMin = 1
)
$ErrorActionPreference = 'Continue'
$refs = 'C:\Users\ethan\kinetic-refs'
. "$refs\pipeline\hidden-desktop.ps1"
. "$refs\pipeline\gpu-lock.ps1"
$sw = [Diagnostics.Stopwatch]::StartNew()
New-Item -ItemType Directory -Force $OutDir | Out-Null
Get-ChildItem $OutDir -File -EA 0 | Remove-Item -Force -EA 0
$r = [ordered]@{ state = 'fail'; reasons = @(); warnings = @(); fps_enforced = $false; gpu_lock = 'none'; exit = $null; timed_out = $false
  fps_median = $null; fps_p5 = $null; duration_s = $null; wall_s = $null; script_errors = 0; stuck = $false; shots = @(); events = $null; notes = @()
  inject_error = [bool]$InjectError; started = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'); exe = $Exe }
function Save-Gate {
  $r.wall_s = [int]$sw.Elapsed.TotalSeconds
  ($r | ConvertTo-Json -Depth 5) | Set-Content (Join-Path $OutDir 'gate.json') -Encoding UTF8
  $lines = @(('replay gate: ' + $r.state.ToUpper() + ' (' + $r.wall_s + ' s wall)'),
    ('fps median ' + $r.fps_median + ', p5 ' + $r.fps_p5 + ' (enforced: ' + $r.fps_enforced + ', gpu lock: ' + $r.gpu_lock + ')'),
    ('session ' + $r.duration_s + ' s, exit ' + $r.exit + ', script errors ' + $r.script_errors + ', stuck ' + $r.stuck))
  foreach ($x in $r.reasons) { $lines += ('FAIL: ' + $x) }
  foreach ($x in $r.warnings) { $lines += ('warning: ' + $x) }
  foreach ($x in $r.notes) { $lines += ('note: ' + $x) }
  [IO.File]::WriteAllLines((Join-Path $OutDir 'gate.txt'), [string[]]$lines)
}
function Done {
  Save-Gate
  $sum = if ($r.reasons.Count) { $r.reasons -join ' | ' } elseif ($r.state -eq 'skipped') { $r.warnings -join ' | ' } else { 'fps ' + $r.fps_median + ' session ' + $r.duration_s + 's' }
  Write-Output ('GATE ' + $r.state + ' ' + $sum)
  exit 0
}

if (-not (Test-Path $Exe)) { $r.reasons += 'exe missing'; Done }
if (-not (Test-Path $ReplayFile)) { $r.reasons += ('replay file missing: ' + $ReplayFile); Done }
if (Test-Path "$refs\gaming.flag") { $r.state = 'skipped'; $r.warnings += 'gaming.flag is set, replay not run'; Done }
$free = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 1)
if ($free -lt $RamFloorGB) { $r.state = 'skipped'; $r.warnings += ('only ' + $free + ' GB RAM free, floor is ' + $RamFloorGB + ' GB'); Done }

# GPU: never cut a Strata job in half. Strata running: no lock, FPS only reported. Otherwise take the lock (short wait).
$haveLock = $false
if (Test-StrataJobActive) { $r.gpu_lock = 'skipped (Strata job running)'; $r.warnings += 'Strata job running on the GPU, FPS reported but not enforced' }
else {
  $haveLock = Enter-GpuLock 'autobuild-replay' $GpuWaitMin
  if ($haveLock) { $r.gpu_lock = 'held'; $r.fps_enforced = $true }
  else { $cur = Get-GpuLock; $r.gpu_lock = ('busy (' + $(if ($cur) { $cur.lane } else { '?' }) + ')'); $r.warnings += 'GPU lock busy, FPS reported but not enforced' }
}

$log = Join-Path $OutDir 'game.log'
$a = @()
if ($ProjectPath) { $a += @('--path', ('"' + $ProjectPath + '"')) }
$a += @('--audio-driver', 'Dummy', '--resolution', '1280x720', '--position', '0,0', '--log-file', ('"' + $log + '"'), '--',
  '--quiet', ('--replay="' + $ReplayFile + '"'), ('--replay-out="' + $OutDir + '"'))
if ($InjectError) { $a += '--replay-inject-error' }
$cwd = Split-Path $Exe
try {
  $gamePid = [KDesk]::Start('KineticReplay', $Exe, ($a -join ' '), $cwd)
  if ($gamePid -le 0) { $r.reasons += ('launch failed ' + $gamePid); [KDesk]::Done() }
  else {
    try { (Get-Process -Id $gamePid -EA Stop).PriorityClass = 'BelowNormal' } catch {}
    $lastLock = $sw.Elapsed
    while (-not [KDesk]::Wait(500)) {
      # Child processes (console wrapper runs) get BelowNormal too.
      Get-CimInstance Win32_Process -Filter ('ParentProcessId=' + $gamePid) -EA 0 | ForEach-Object { try { $cp = Get-Process -Id $_.ProcessId -EA Stop; if ($cp.PriorityClass -ne 'BelowNormal') { $cp.PriorityClass = 'BelowNormal' } } catch {} }
      if ($haveLock -and ($sw.Elapsed - $lastLock).TotalSeconds -gt 20) { Update-GpuLock; $lastLock = $sw.Elapsed }
      if ($sw.Elapsed.TotalSeconds -gt $TimeoutSec) { [KDesk]::Kill(); $r.timed_out = $true; $r.reasons += ('hang: no exit after ' + $TimeoutSec + ' s'); break }
      if (Test-Path "$refs\gaming.flag") { [KDesk]::Kill(); $r.state = 'skipped'; $r.warnings += 'gaming.flag appeared, replay stopped'; break }
      if (((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB) -lt ($RamFloorGB - 1)) { [KDesk]::Kill(); $r.state = 'skipped'; $r.warnings += 'free RAM fell under the floor minus 1 GB, replay stopped'; break }
    }
    Start-Sleep -Milliseconds 400
    $r.exit = [KDesk]::ExitCode(); [KDesk]::Done()
  }
} finally {
  if ($haveLock) { Exit-GpuLock }
}
if ([KDesk]::GuardHits -gt 0) { $r.reasons += 'the game clipped the mouse (cursor guard fired)' }
if ($r.state -eq 'skipped') { Done }

# Evaluate
$rj = Join-Path $OutDir 'replay.json'
$rep = $null
if (Test-Path $rj) { try { $rep = Get-Content $rj -Raw | ConvertFrom-Json } catch { $r.reasons += 'replay.json unreadable' } }
elseif (-not $r.timed_out) { $r.reasons += 'crash: the game wrote no replay.json' }
if ($r.exit -ne $null -and $r.exit -ne 0 -and -not $r.timed_out) { $r.reasons += ('non-zero exit ' + $r.exit) }
$errs = @()
if (Test-Path $log) { $errs = @(Select-String -Path $log -Pattern 'SCRIPT ERROR|Parse Error' -CaseSensitive -EA 0) }
$r.script_errors = $errs.Count
foreach ($e in ($errs | Select-Object -First 3)) { $r.reasons += ('log: ' + $e.Line.Trim()) }
if ($errs.Count -gt 3) { $r.reasons += ('and ' + ($errs.Count - 3) + ' more script errors') }
if ($rep) {
  $r.fps_median = $rep.fps_median; $r.fps_p5 = $rep.fps_p5; $r.duration_s = $rep.duration_s; $r.stuck = [bool]$rep.stuck
  $r.shots = @($rep.shots); $r.events = $rep.events; $r.notes = @($rep.notes)
  if ($rep.stuck) { $r.reasons += 'stuck player: ' + (@($rep.notes | Where-Object { $_ -like 'STUCK*' }) -join ' ') }
  if ($rep.result_code -ne 0 -and -not $rep.stuck) { $r.reasons += ('replay ended early: ' + $rep.reason) }
  if ([int]$rep.steps_done -lt [int]$rep.steps_total) { $r.reasons += ('replay stopped at step ' + $rep.steps_done + ' of ' + $rep.steps_total) }
  # FPS is warn-only (Ethan, Dec 14 12:23 PM ET: DLSS 4 will carry visuals). Logged and shown, never a fail.
  if ([double]$rep.fps_median -lt $MinFps) { $r.warnings += ('median FPS ' + $rep.fps_median + ' under ' + $MinFps + ' (warn only' + $(if ($r.fps_enforced) { ', GPU lock held' } else { ', GPU shared' }) + ')') }
  if (@($rep.shots).Count -lt 4) { $r.warnings += ('only ' + @($rep.shots).Count + ' of 4 screenshots') }
}
if ($r.reasons.Count -eq 0) { $r.state = 'pass' }
Done
