# KINETIC Godot gate: forbidden content and asset hygiene, headless import, headless smoke test,
# headless playtest route, frame budget, and (opt-in with -Screens) a screenshot compare.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File godot/tools/gate.ps1 [-LogDir dir] [-Godot path] [-Screens]
param([string]$LogDir = "", [string]$Godot = $env:KINETIC_GODOT, [switch]$Screens)
$ErrorActionPreference = 'Continue'
if (-not $Godot) { $Godot = 'C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe' }
$proj = Split-Path -Parent $PSScriptRoot
$repo = Split-Path -Parent $proj
if (-not $LogDir) { $LogDir = Join-Path $env:TEMP 'kinetic-gate' }
New-Item -ItemType Directory -Force $LogDir | Out-Null
$fail = @()
$notes = @()

# 1. Forbidden content. The patterns are built from pieces so this file never contains them.
$dash = [string][char]0x2014
$bad1 = 'sm_' + '237'
$bad2 = 'dumm' + 'ies'
$textExt = '.gd', '.tscn', '.tres', '.gdshader', '.gdshaderinc', '.md', '.txt', '.cfg', '.godot', '.ps1', '.json', '.gitignore', '.uid', '.ini', '.csv', '.svg', '.py', '.sh', '.bat', '.cmd', '.yml', '.yaml', '.toml', '.html', '.css', '.js'
$retiredRendering = 'psx|psx_post|psx_toggle|render_style|RenderStyle|KINETIC_RENDER_STYLE|vertex_snap|dither|low_res'
# Skip local assets and engine caches before descending into directories.
function GetProjectFiles([string]$dir) {
  foreach ($entry in (Get-ChildItem -LiteralPath $dir -Force)) {
    if ($entry.PSIsContainer) {
      if ($entry.Name -eq '.godot' -or $entry.FullName -eq (Join-Path $proj 'assets\thirdparty')) { continue }
      if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
      GetProjectFiles $entry.FullName
    } else { $entry }
  }
}
$files = @(GetProjectFiles $proj)
foreach ($f in $files) {
  $rel = $f.FullName.Substring($repo.Length + 1)
  if ($f.Length -gt 5MB) { $fail += "file over 5 MB: $rel" }
  if ($f.Name -match $bad1 -or $f.Name -match $bad2) { $fail += "forbidden file name: $rel" }
  if ($f.Extension -in '.glb', '.gltf', '.fbx', '.blend', '.obj') { $fail += "model file outside godot/assets/thirdparty: $rel" }
  if ($f.Extension -in $textExt -or $f.Name -eq '.gitignore') {
    $t = [IO.File]::ReadAllText($f.FullName)
    # Docs and tests may name the retired look (history, guard checks); code comments may too.
    $isDocOrTest = $f.FullName.StartsWith((Join-Path $proj 'docs\')) -or $f.FullName.StartsWith((Join-Path $proj 'tests\'))
    $codeText = if ($f.Extension -eq '.gd') { ($t -split "`n" | ForEach-Object { $_ -replace '#.*$', '' }) -join "`n" } else { $t }
    if ($f.FullName -ne $PSCommandPath -and -not $isDocOrTest -and $codeText -match $retiredRendering) {
      $fail += "retired rendering reference in $rel"
    }
    if ($t.Contains($dash)) { $fail += "em dash in $rel" }
    if ($t -match $bad1 -or $t -match $bad2) { $fail += "forbidden reference in $rel" }
    if ($f.Extension -eq '.gd' -and $f.FullName -ne (Join-Path $proj 'scripts\debug\quiet_mode.gd')) {
      # The approved wrapper is allowed; raw setters, assignments and warps are not.
      $mouseCheck = $t -creplace '\bQuietMode\.set_mouse_mode\s*\(', ''
      if ($mouseCheck -cmatch '\bInput\s*\.\s*mouse_mode\s*=(?!=)|\bset_mouse_mode\s*\(|warp_mouse') {
        $fail += "unsafe mouse access in ${rel}: use QuietMode.set_mouse_mode"
      }
    }
  }
}

# 2. Third-party packs must stay local: ignored by git, never tracked or staged.
Push-Location $repo
git check-ignore -q godot/assets/thirdparty/probe/probe.glb
if ($LASTEXITCODE -ne 0) { $fail += 'godot/assets/thirdparty is not git-ignored' }
$tracked = @(git ls-files -- godot/assets/thirdparty)
if ($tracked.Count -gt 0) { $fail += "third-party files are tracked: $($tracked[0])" }
$staged = @(git diff --cached --name-only | Where-Object { $_ -match 'assets/thirdparty/' -or $_ -match '\.(glb|gltf|fbx|blend)$' -or $_ -match $bad2 })
if ($staged.Count -gt 0) { $fail += "third-party or model files staged: $($staged[0])" }
Pop-Location

function RunGodot($argList, $log, $timeoutMs) {
  $p = Start-Process -FilePath $Godot -ArgumentList $argList -NoNewWindow -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err"
  $null = $p.Handle  # cache the handle so ExitCode is available after WaitForExit(timeout)
  if (-not $p.WaitForExit($timeoutMs)) { $p.Kill(); return 124 }
  return $p.ExitCode
}
# Screenshot compare skeleton: runs tests/capture.gd (windowed) and compares each PNG against
# godot/tests/golden by sampling a pixel grid. Off unless -Screens is passed.
function Test-ScreenshotCompare {
  $capture = Join-Path $proj 'tests\capture.gd'
  $golden = Join-Path $proj 'tests\golden'
  if (-not (Test-Path $capture)) { $script:notes += 'screens: SKIP (tests/capture.gd missing)'; return }
  $outDir = Join-Path $LogDir 'screens'
  New-Item -ItemType Directory -Force $outDir | Out-Null
  $exe = $Godot -replace '_console\.exe$', '.exe'
  if (-not (Test-Path $exe)) { $exe = $Godot }
  $p = Start-Process -FilePath $exe -ArgumentList @('--path', "`"$proj`"", '--script', 'res://tests/capture.gd', '--', "--out=$($outDir -replace '\\', '/')") -PassThru -RedirectStandardOutput "$LogDir\capture.log" -RedirectStandardError "$LogDir\capture.log.err"
  $null = $p.Handle
  if (-not $p.WaitForExit(120000)) { $p.Kill(); $script:fail += 'screens: capture timed out'; return }
  if (-not (Test-Path $golden)) { $script:notes += 'screens: captured, no tests/golden folder to compare'; return }
  Add-Type -AssemblyName System.Drawing
  foreach ($g in (Get-ChildItem -LiteralPath $golden -Filter *.png)) {
    $shot = Join-Path $outDir $g.Name
    if (-not (Test-Path $shot)) { $script:fail += "screens: missing capture $($g.Name)"; continue }
    $a = [Drawing.Bitmap]::new($g.FullName); $b = [Drawing.Bitmap]::new($shot)
    try {
      if ($a.Width -ne $b.Width -or $a.Height -ne $b.Height) { $script:fail += "screens: size differs for $($g.Name)"; continue }
      $sum = 0.0; $n = 0
      for ($y = 0; $y -lt 36; $y++) { for ($x = 0; $x -lt 64; $x++) {
        $ca = $a.GetPixel([int]($x * ($a.Width - 1) / 63), [int]($y * ($a.Height - 1) / 35))
        $cb = $b.GetPixel([int]($x * ($b.Width - 1) / 63), [int]($y * ($b.Height - 1) / 35))
        $sum += ([math]::Abs($ca.R - $cb.R) + [math]::Abs($ca.G - $cb.G) + [math]::Abs($ca.B - $cb.B)) / 3.0; $n++
      } }
      $diff = $sum / $n
      if ($diff -gt 12.0) { $script:fail += ('screens: {0} differs from golden (mean {1:N1})' -f $g.Name, $diff) }
      else { $script:notes += ('screens: {0} matches (mean {1:N1})' -f $g.Name, $diff) }
    } finally { $a.Dispose(); $b.Dispose() }
  }
}
$errPat = 'SCRIPT ERROR|Parse Error|SMOKE FAIL|ERROR: KINETIC'

# 3. Headless import
if (Test-Path $Godot) {
  $null = RunGodot @('--headless', '--path', "`"$proj`"", '--import') "$LogDir\import.log" 1800000
  $ie = @(Select-String -Path "$LogDir\import.log", "$LogDir\import.log.err" -Pattern 'SCRIPT ERROR|Parse Error' -EA 0)
  if ($ie.Count -gt 0) { $fail += "import errors: $($ie[0].Line)" }

  # 4. Headless smoke test
  $sc = RunGodot @('--headless', '--path', "`"$proj`"", '--script', 'res://tests/smoke.gd') "$LogDir\smoke.log" 600000
  $ok = Select-String -Path "$LogDir\smoke.log" -Pattern 'SMOKE OK' -Quiet
  $se = @(Select-String -Path "$LogDir\smoke.log", "$LogDir\smoke.log.err" -Pattern $errPat -Context 0, 3 -EA 0)
  if ($sc -ne 0) { $fail += "smoke exit code $sc" }
  if (-not $ok) { $fail += 'smoke did not print SMOKE OK' }
  foreach ($e in ($se | Select-Object -First 6)) { $fail += "smoke: $($e.Line.Trim()) $($e.Context.PostContext -join ' ')" }

  # 5. Headless playtest route. A missing runner is a SKIP, not a failure.
  $runner = Join-Path $proj 'scripts\debug\playtest_runner.gd'
  $route = 'res://tests/routes/hub_route.json'
  $playErr = 'SCRIPT ERROR|Parse Error|PLAYTEST FAIL'
  if ((Test-Path $runner) -and (Test-Path (Join-Path $proj 'tests\routes\hub_route.json'))) {
    # A SceneTree runner is started with --script; a Node runner hooks itself into main.tscn from the user args.
    $runnerArgs = @()
    if ([IO.File]::ReadAllText($runner) -match '(?m)^extends\s+SceneTree') { $runnerArgs = @('--script', 'res://scripts/debug/playtest_runner.gd') }
    # Fixed 60 fps keeps game time deterministic and fast; 2400 frames is the 40 second game time cap.
    $pArgs = @('--headless', '--path', "`"$proj`"", '--fixed-fps', '60', '--quit-after', '2400') + $runnerArgs + @('--', '--playtest', "--route=$route")
    $pc = RunGodot $pArgs "$LogDir\playtest.log" 90000
    $pOk = Select-String -Path "$LogDir\playtest.log" -Pattern 'PLAYTEST OK' -Quiet
    $pe = @(Select-String -Path "$LogDir\playtest.log", "$LogDir\playtest.log.err" -Pattern $playErr -Context 0, 3 -EA 0)
    foreach ($e in ($pe | Select-Object -First 6)) { $fail += "playtest: $($e.Line.Trim()) $($e.Context.PostContext -join ' ')" }
    if ($pc -eq 124) { $fail += 'playtest timed out after 90 s wall time' }
    elseif ($pe.Count -eq 0 -and -not $pOk) { $fail += "playtest did not print PLAYTEST OK (exit $pc)" }
    elseif ($pOk) { $notes += 'playtest: OK' }

    # 6. Frame budget: needs perf_budget.gd and frame_stats.gd. Real frame deltas, so no --fixed-fps here.
    $budgetFile = Join-Path $proj 'scripts\systems\perf_budget.gd'
    $statsFile = Join-Path $proj 'scripts\debug\frame_stats.gd'
    if ((Test-Path $budgetFile) -and (Test-Path $statsFile)) {
      $budgetMs = 0.0
      $bt = [IO.File]::ReadAllText($budgetFile)
      if ($bt -match '"headless_logic"\s*:\s*\{[^}]*"avg_ms"\s*:\s*([0-9.]+)') { $budgetMs = [double]$Matches[1] }
      elseif ($bt -match '"target"\s*:\s*\{[^}]*"avg_ms"\s*:\s*([0-9.]+)') { $budgetMs = [double]$Matches[1] }
      $fArgs = @('--headless', '--path', "`"$proj`"") + $runnerArgs + @('--', '--playtest', "--route=$route", '--perf-report')
      $fc = RunGodot $fArgs "$LogDir\perf.log" 75000
      $fe = @(Select-String -Path "$LogDir\perf.log", "$LogDir\perf.log.err" -Pattern $playErr -Context 0, 3 -EA 0)
      foreach ($e in ($fe | Select-Object -First 3)) { $fail += "perf run: $($e.Line.Trim()) $($e.Context.PostContext -join ' ')" }
      $line = @(Select-String -Path "$LogDir\perf.log" -Pattern '^PERF_REPORT (.*)$' -EA 0) | Select-Object -Last 1
      if ($fc -eq 124) { $notes += 'WARN perf: run timed out, no budget check' }
      elseif (-not $line -or $budgetMs -le 0) { $notes += 'WARN perf: no PERF_REPORT or budget found, no budget check' }
      else {
        $rep = $null
        try { $rep = $line.Matches[0].Groups[1].Value | ConvertFrom-Json } catch { $rep = $null }
        if (-not $rep) { $notes += 'WARN perf: PERF_REPORT was not valid JSON' }
        else {
          # Prefer explicit process plus physics times; otherwise the uncapped headless frame delta covers both.
          $avg = if ($rep.PSObject.Properties['process_ms'] -and $rep.PSObject.Properties['physics_ms']) { [double]$rep.process_ms + [double]$rep.physics_ms } else { [double]$rep.avg_ms }
          $frames = [int]$rep.frames
          # Headless numbers that look wrong only warn: too few frames, zero time, or a vsync or fixed-fps lock.
          if ($frames -lt 60 -or $avg -le 0.01 -or [math]::Abs($avg - 16.667) -lt 0.05 -or [math]::Abs($avg - 8.333) -lt 0.05) {
            $notes += ('WARN perf: headless numbers look wrong (frames {0}, avg {1:N3} ms), not gating' -f $frames, $avg)
          } elseif ($avg -gt $budgetMs) {
            $fail += ('frame budget: avg physics plus process {0:N3} ms > budget {1} ms' -f $avg, $budgetMs)
          } else { $notes += ('perf: avg {0:N3} ms within budget {1} ms ({2} frames)' -f $avg, $budgetMs, $frames) }
        }
      }
    } else { $notes += 'perf: SKIP (perf_budget.gd or frame_stats.gd missing)' }
  } else { $notes += 'playtest: SKIP (playtest_runner.gd or route missing)' }

  # 7. Screenshot compare, opt-in so the default gate stays fast.
  if ($Screens) { Test-ScreenshotCompare }
} else { $fail += "Godot not found at $Godot" }

$notes | ForEach-Object { $_ }
if ($fail.Count -eq 0) { 'GATE PASS' | Tee-Object "$LogDir\summary.txt"; exit 0 }
(@('GATE FAIL') + $fail) | Tee-Object "$LogDir\summary.txt"
exit 1
