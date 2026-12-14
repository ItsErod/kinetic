# Tag and publish a Godot build of KINETIC from a PC Auto Build.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File tools\release-godot.ps1 -Tag v0.2.0-preview.2 -Build 0.2.0-dev.600 [-Prerelease] [-NotesFile notes.md] [-NoMac]
# Attaches a Windows zip and, from Dec 14 2026, a macOS zip (KINETIC.app, universal, ad-hoc signed) made by the PC task KINETIC Mac Build.
# The macOS zip must exist for the same Auto Build (hub-logs\builds\mac\KINETIC-v<Build>-macos.zip); -NoMac releases Windows only.
# Run from the repo folder. Needs git and an authenticated gh. Never force-pushes.
param(
  [Parameter(Mandatory = $true)][string]$Tag,
  [Parameter(Mandatory = $true)][string]$Build,
  [switch]$Prerelease,
  [string]$NotesFile = '',
  [string]$BuildsDir = (Join-Path $env:USERPROFILE 'Desktop\KINETIC Builds'),
  [string]$MacDir = (Join-Path $env:USERPROFILE 'kinetic-refs\hub-logs\builds\mac'),
  [switch]$NoMac
)
$ErrorActionPreference = 'Stop'
if ($Tag -like 'v0.1.*') { throw 'v0.1.x is the Bevy line. Its zip comes from the Release workflow, not this script.' }

$src = Join-Path $BuildsDir ('KINETIC v' + $Build)
$exe = Join-Path $src 'KINETIC.exe'
$ver = Join-Path $src 'version.txt'
if (-not (Test-Path $exe) -or -not (Test-Path $ver)) { throw ('Build not found: ' + $src) }

$macSrc = Join-Path $MacDir ('KINETIC-v' + $Build + '-macos.zip')
if (-not $NoMac -and -not (Test-Path $macSrc)) { throw ('macOS zip not found: ' + $macSrc + ' (wait for KINETIC Mac Build, or pass -NoMac)') }

$commitLine = Get-Content $ver | Where-Object { $_ -like 'Commit:*' } | Select-Object -First 1
if (-not $commitLine) { throw 'No Commit: line in version.txt' }
$commit = $commitLine.Substring(7).Trim()
Write-Host ('Build ' + $Build + ' is commit ' + $commit)

git fetch --quiet origin
if ($LASTEXITCODE -ne 0) { throw 'git fetch failed' }
git cat-file -e ($commit + '^{commit}')
if ($LASTEXITCODE -ne 0) { throw ('Commit not found locally: ' + $commit) }
$existing = git tag --list $Tag
if ($existing) { throw ('Tag already exists: ' + $Tag) }

git tag -a $Tag $commit -m ('KINETIC ' + $Tag + ' (' + $Build + ')')
if ($LASTEXITCODE -ne 0) { throw 'git tag failed' }
git push origin $Tag
if ($LASTEXITCODE -ne 0) { throw 'git push of the tag failed' }

$work = Join-Path $env:TEMP ('kinetic-release-' + $Tag)
$stage = Join-Path $work ('KINETIC-' + $Tag + '-windows')
if (Test-Path $work) { Remove-Item -Recurse -Force $work }
New-Item -ItemType Directory -Force -Path $stage | Out-Null
Copy-Item $exe $stage
Copy-Item $ver $stage
$zip = Join-Path $work ('KINETIC-' + $Tag + '-windows.zip')
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -CompressionLevel Optimal
Write-Host ('Zip ' + $zip + ' ' + (Get-Item $zip).Length + ' bytes')
$assets = @($zip)
if (-not $NoMac) {
  $macZip = Join-Path $work ('KINETIC-' + $Tag + '-macos.zip')
  Copy-Item $macSrc $macZip
  $assets += $macZip
  Write-Host ('Mac zip ' + $macZip + ' ' + (Get-Item $macZip).Length + ' bytes')
}

if (-not $NotesFile) {
  $NotesFile = Join-Path $work 'notes.md'
  $short = $commit.Substring(0, 7)
  $lines = @(
    ('KINETIC ' + $Tag + ', a Godot 4 build.'),
    '',
    ('Built from commit ' + $short + ' (Auto Build ' + $Build + ').'),
    '',
    'How to run:',
    ('1. Download KINETIC-' + $Tag + '-windows.zip and extract it.'),
    '2. Run KINETIC.exe. The game data is packed inside the exe.',
    '',
    ('macOS (Apple Silicon and Intel): download KINETIC-' + $Tag + '-macos.zip, unzip it and open KINETIC.app.'),
    'It is ad-hoc signed, not notarized: the first time, right click KINETIC.app and choose Open.',
    '',
    'version.txt in the zip lists the exact build and commit.'
  )
  $lines | Set-Content -Path $NotesFile -Encoding UTF8
}

$ghArgs = @('release', 'create', $Tag) + $assets + @('--verify-tag', '--title', ('KINETIC ' + $Tag), '--notes-file', $NotesFile)
if ($Prerelease) { $ghArgs += '--prerelease' }
& gh @ghArgs
if ($LASTEXITCODE -ne 0) { throw 'gh release create failed' }
Write-Host 'Done'
