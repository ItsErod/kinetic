# Build and install the KINETIC Worker Monitor tray app on this Windows PC. Run from tools\worker-monitor.
# Hidden and low priority: no console window, builds at BelowNormal priority, starts the app hidden in the tray.
# Needs Rust (cargo) on the PC. The app registers its own launch-at-login entry (HKCU Run) the first time it starts.
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$src = Join-Path $here 'src-tauri'
$dest = Join-Path $env:LOCALAPPDATA 'KineticWorkerMonitor'
$cargo = Join-Path $env:USERPROFILE '.cargo\bin\cargo.exe'
if (-not (Test-Path $cargo)) { $cargo = (Get-Command cargo.exe -ErrorAction SilentlyContinue).Source }
if (-not $cargo) { Write-Output 'cargo not found: install Rust first (rustup)'; exit 2 }
$p = Start-Process -FilePath $cargo -ArgumentList @('build', '--release') -WorkingDirectory $src -WindowStyle Hidden -PassThru -Wait
if ($p.ExitCode -ne 0) { Write-Output ('build failed, exit ' + $p.ExitCode); exit 1 }
$exe = Join-Path $src 'target\release\kinetic-worker-monitor.exe'
if (-not (Test-Path $exe)) { Write-Output 'exe not found after build'; exit 1 }
Get-Process kinetic-worker-monitor -ErrorAction SilentlyContinue | Stop-Process -Force
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item $exe (Join-Path $dest 'kinetic-worker-monitor.exe') -Force
$run = Start-Process -FilePath (Join-Path $dest 'kinetic-worker-monitor.exe') -ArgumentList '--hidden' -WindowStyle Hidden -PassThru
try { $run.PriorityClass = 'BelowNormal' } catch {}
Write-Output ('installed to ' + $dest + ' and started (pid ' + $run.Id + ')')
