# KINETIC Godot gate: forbidden content and asset hygiene, headless import, headless smoke test.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File godot/tools/gate.ps1 [-LogDir dir] [-Godot path]
param([string]$LogDir = "", [string]$Godot = $env:KINETIC_GODOT)
$ErrorActionPreference = 'Continue'
if (-not $Godot) { $Godot = 'C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe' }
$proj = Split-Path -Parent $PSScriptRoot
$repo = Split-Path -Parent $proj
if (-not $LogDir) { $LogDir = Join-Path $env:TEMP 'kinetic-gate' }
New-Item -ItemType Directory -Force $LogDir | Out-Null
$fail = @()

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
} else { $fail += "Godot not found at $Godot" }

if ($fail.Count -eq 0) { 'GATE PASS' | Tee-Object "$LogDir\summary.txt"; exit 0 }
(@('GATE FAIL') + $fail) | Tee-Object "$LogDir\summary.txt"
exit 1
