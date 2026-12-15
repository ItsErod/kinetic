<#
KINETIC automated test recording.

  powershell -ExecutionPolicy Bypass -File Tools\record-test.ps1 -Note "what changed"

1. Builds KineticEditor (skip with -NoBuild).
2. Runs the game with -KineticAutoTest at a fixed 30 fps, 854x480, dumping every frame (-dumpmovie). The auto test
   walks, wall runs, aims and fires a magazine, reloads (empty and tactical) and slides, then quits.
3. Checks the log: every test phase must appear and there must be no math errors, ensures or crashes.
4. Encodes the frames to a small H.264 480p clip and adds it to the recordings checkout (a git worktree on the
   "recordings" branch, default ..\..\..\kinetic-recordings next to this repo), with clips.json and an index.html
   listing the clips newest first with the date, the note and the result. It commits there.
   It only pushes with -Push. The GitHub repo is public, so do not push unless the clips may be public.
#>
param(
    [string]$Note = "",
    # Course (the grey box test course) or Rooftops (the megacity rooftops route).
    [ValidateSet("Course", "Rooftops")][string]$Map = "Course",
    [switch]$NoBuild,
    [switch]$Push,
    [string]$Recordings = ""
)
$ErrorActionPreference = "Stop"
$Proj = Resolve-Path (Join-Path $PSScriptRoot "..")
$Repo = Resolve-Path (Join-Path $Proj "..\..")
if (-not $Recordings) { $Recordings = Join-Path (Split-Path $Repo -Parent) "kinetic-recordings" }
$UE = if ($env:UE_ROOT) { $env:UE_ROOT } else { "C:\Program Files\Epic Games\UE_5.9" }
$Editor = Join-Path $UE "Engine\Binaries\Win64\UnrealEditor.exe"
$Uproject = Join-Path $Proj "Kinetic.uproject"
$Ffmpeg = (Get-Command ffmpeg -ErrorAction SilentlyContinue).Source
if (-not $Ffmpeg) {
    $Ffmpeg = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter ffmpeg.exe -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
}
if (-not $Ffmpeg) { throw "ffmpeg not found. Install it with: winget install Gyan.FFmpeg" }

$Work = Join-Path $Proj "Saved\Recording"
New-Item -ItemType Directory -Force $Work | Out-Null

if (-not $NoBuild) {
    Write-Host "Building..."
    & cmd /c "`"$UE\Engine\Build\BatchFiles\Build.bat`" KineticEditor Win64 Development -Project=`"$Uproject`" -WaitMutex" *> (Join-Path $Work "build.log")
    if ($LASTEXITCODE -ne 0) { throw "Build failed, see $Work\build.log" }
}

$Frames = Join-Path $Proj "Saved\Screenshots\WindowsEditor"
Remove-Item -Recurse -Force $Frames -ErrorAction SilentlyContinue
$Log = Join-Path $Work "test.log"
Write-Host "Running the auto test..."
$p = Start-Process -FilePath $Editor -PassThru -ArgumentList @(
    "`"$Uproject`"", "-game", "-windowed", "-ResX=854", "-ResY=480", "-KineticAutoTest", "-KineticMap=$Map", "-benchmark", "-fps=30",
    "-dumpmovie", "-unattended", "-nosplash", "-nosound", "-log", "-abslog=`"$Log`"")
if (-not $p.WaitForExit(600000)) { $p.Kill(); throw "The test run did not finish in 10 minutes." }

# Check the run.
$text = Get-Content $Log -Raw
$phases = if ($Map -eq "Rooftops") {
    @("rooftop look", "roof run", "billboard wall run", "land on the east roof", "skyline pan", "helipad", "data roof", "fall and respawn", "extraction: download", "extraction: escape to the pad", "extraction: clear the LZ", "extraction: hold the pad", "extraction: board", "extraction: extracted", "done")
} else { @("idle look", "run", "wall run", "ADS full auto", "empty reload", "hip fire burst", "tactical reload", "run and slide", "soldier close-up", "tablet raise", "tablet pages", "tablet lower", "smart grenade", "done") }
$missing = $phases | Where-Object { $text -notmatch [regex]::Escape("KINETIC TEST: $_") }
$bad = @()
foreach ($pat in @("InverseFast", "Ensure condition failed", "Fatal error", "Unhandled Exception", "control rotation was not finite")) {
    if ($text -match [regex]::Escape($pat)) { $bad += $pat }
}
$wallRun = $text -match "KINETIC TEST: wall run"
$status = if ($missing.Count -eq 0 -and $bad.Count -eq 0) { "pass" } else { "FAIL" }
$detail = @()
if ($missing.Count) { $detail += "missing phases: " + ($missing -join ", ") }
if ($bad.Count) { $detail += "log errors: " + ($bad -join ", ") }
Write-Host "Test result: $status $($detail -join '; ')"

# Encode.
$count = (Get-ChildItem $Frames -Filter "MovieFrame*.png" -ErrorAction SilentlyContinue).Count
if ($count -lt 30) { throw "Only $count frames were dumped." }
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$clipName = "kinetic-$stamp.mp4"
$clip = Join-Path $Work $clipName
& $Ffmpeg -y -loglevel error -framerate 30 -i (Join-Path $Frames "MovieFrame%05d.png") -vf "scale=-2:480" `
    -c:v libx264 -preset slow -crf 30 -pix_fmt yuv420p -movflags +faststart $clip
if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed" }
$poster = Join-Path $Work ($clipName -replace '\.mp4$', '.jpg')
& $Ffmpeg -y -loglevel error -ss 6.5 -i $clip -frames:v 1 -q:v 5 $poster

# Add to the recordings checkout. git writes progress to stderr, which PowerShell would treat as an error.
$ErrorActionPreference = "Continue"
if (-not (Test-Path (Join-Path $Recordings ".git"))) {
    Push-Location $Repo
    git worktree add --orphan -b recordings $Recordings 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { git worktree add $Recordings recordings }
    Pop-Location
}
$clipsDir = Join-Path $Recordings "clips"
New-Item -ItemType Directory -Force $clipsDir | Out-Null
Copy-Item $clip, $poster $clipsDir

$commit = (git -C $Repo rev-parse --short HEAD).Trim()
$branch = (git -C $Repo rev-parse --abbrev-ref HEAD).Trim()
$jsonPath = Join-Path $Recordings "clips.json"
$list = @()
if (Test-Path $jsonPath) { $list = @(Get-Content $jsonPath -Raw | ConvertFrom-Json) }
$entry = [pscustomobject]@{
    file = "clips/$clipName"; poster = "clips/" + (Split-Path $poster -Leaf)
    date = (Get-Date -Format "yyyy-MM-dd HH:mm"); note = $(if ($Map -ne "Course") { "[$Map] $Note" } else { $Note }); commit = $commit; branch = $branch
    status = $status; detail = ($detail -join "; "); size_kb = [int]((Get-Item $clip).Length / 1KB)
}
$list = @($entry) + $list
$list | ConvertTo-Json -Depth 4 | Set-Content -Encoding utf8 $jsonPath

function Esc([string]$s) { [System.Net.WebUtility]::HtmlEncode($s) }
$rows = foreach ($c in $list) {
    $cls = if ($c.status -eq "pass") { "pass" } else { "fail" }
    @"
<article>
  <video src="$($c.file)" poster="$($c.poster)" controls preload="none" width="854" height="480"></video>
  <div class="meta"><span class="date">$(Esc $c.date)</span> <span class="$cls">$(Esc $c.status)</span>
  <span class="commit">$(Esc $c.branch) @ $(Esc $c.commit)</span> <span class="size">$($c.size_kb) KB</span></div>
  <p>$(Esc $c.note)</p>$(if ($c.detail) { "<p class=`"fail`">$(Esc $c.detail)</p>" })
</article>
"@
}
@"
<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>KINETIC test recordings</title>
<style>
body { background:#111214; color:#ddd; font:15px/1.5 system-ui, sans-serif; max-width:900px; margin:2em auto; padding:0 1em; }
h1 { font-size:20px; letter-spacing:.08em; }
article { margin:0 0 2.5em; }
video { width:100%; height:auto; background:#000; border-radius:4px; }
.meta { color:#999; font-size:13px; margin-top:.4em; }
.date { color:#eee; font-weight:600; }
.pass { color:#7fd18b; } .fail { color:#ff6b5b; }
.commit, .size { margin-left:.8em; }
</style></head><body>
<h1>KINETIC test recordings</h1>
<p>Automated test run after each build: walk, wall run, aim and fire, reload, slide. Newest first.</p>
$($rows -join "`n")
</body></html>
"@ | Set-Content -Encoding utf8 (Join-Path $Recordings "index.html")

Push-Location $Recordings
git add -A
git commit -q -m "Recording $stamp ($status): $Note"
if ($Push) { git push -u origin recordings }
Pop-Location
Write-Host "Clip: $clipsDir\$clipName ($($entry.size_kb) KB), $status"
if ($status -ne "pass") { exit 2 }
