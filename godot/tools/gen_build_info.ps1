# Writes godot/build_info.json for exported builds.
# Keys: version, sha, built_at, changes (string array), tests (string array).
# Usage: powershell -NoProfile -File godot/tools/gen_build_info.ps1 [-Changes a,b] [-Tests a,b] [-Version x]
param([string[]]$Changes = @(), [string[]]$Tests = @(), [string]$Version = "")
$ErrorActionPreference = 'Stop'
$proj = Split-Path -Parent $PSScriptRoot
if (-not $Version) {
  $m = Select-String -Path (Join-Path $proj 'project.godot') -Pattern '^config/version="(.*)"' | Select-Object -First 1
  $Version = if ($m) { $m.Matches[0].Groups[1].Value } else { 'dev' }
}
$sha = (git -C $proj rev-parse HEAD 2>$null)
if (-not $sha) { $sha = 'unknown' }
if ($Changes.Count -eq 0) { $Changes = @(git -C $proj log -10 --format=%s 2>$null) }
$info = [ordered]@{
  version  = $Version
  sha      = "$sha".Trim()
  built_at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
  changes  = @($Changes | Where-Object { $_ })
  tests    = @($Tests | Where-Object { $_ })
}
$json = ConvertTo-Json -InputObject $info -Depth 4
[IO.File]::WriteAllText((Join-Path $proj 'build_info.json'), $json, (New-Object Text.UTF8Encoding $false))
Write-Host "build_info.json written: $Version $sha"
