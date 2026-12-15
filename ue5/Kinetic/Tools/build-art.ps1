<#
.SYNOPSIS
  Rebuilds every generated KINETIC art asset from the scripts in Tools/ (Content/ is not in git).

.DESCRIPTION
  1. Copies the UE5 mannequin (mesh, skeleton, physics asset, rifle animations) from the engine templates.
  2. Exports SKM_Manny_Simple to FBX for Blender.
  3. Builds the K7 carbine in Blender (black and tan, baked textures) and imports it.
  4. Builds the soldier kit in Blender on Manny's skeleton and imports it with its materials.
  5. Creates the UI materials (wrist tablet hologram).
  Each step writes its log to Saved/Art. Steps can be skipped with -Skip, e.g. -Skip k7,soldier.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File Tools\build-art.ps1
#>
param(
    [string[]]$Skip = @(),
    [string]$Engine = "C:\Program Files\Epic Games\UE_5.9",
    [string]$Blender = "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
)
# Native tools write progress to stderr; failures are found in their logs instead.
$ErrorActionPreference = "Continue"
# -Skip a,b arrives as one string through powershell -File; split it either way.
$Skip = @($Skip | ForEach-Object { $_ -split "," } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Proj = Split-Path -Parent $PSScriptRoot
$UProject = Join-Path $Proj "Kinetic.uproject"
$Cmd = Join-Path $Engine "Engine\Binaries\Win64\UnrealEditor-Cmd.exe"
$Art = Join-Path $Proj "Saved\Art"
New-Item -ItemType Directory -Force $Art | Out-Null

function Invoke-Step($Name, [scriptblock]$Body) {
    if ($Skip -contains $Name) { Write-Host "skip  $Name"; return }
    Write-Host "step  $Name"
    $t = Get-Date
    & $Body
    Write-Host ("done  {0} ({1:N0} s)" -f $Name, ((Get-Date) - $t).TotalSeconds)
}

function Invoke-UnrealPython($Script, $Log, [switch]$Render) {
    $uargs = @($UProject, "-run=pythonscript", "-script=$Script", "-unattended", "-nosplash", "-nop4")
    if ($Render) { $uargs += "-AllowCommandletRendering" } else { $uargs += "-nullrhi" }
    & $Cmd @uargs *> (Join-Path $Art $Log)
    if (Select-String -Path (Join-Path $Art $Log) -Pattern "Failed to compile Material|Traceback" -Quiet) {
        Write-Warning "check Saved\Art\$Log"
    }
}

function Invoke-Blender($Script, $Log, [string[]]$ScriptArgs) {
    & $Blender --background --factory-startup --python $Script -- @ScriptArgs *> (Join-Path $Art $Log)
    if (Select-String -Path (Join-Path $Art $Log) -Pattern "Traceback|Error:" -Quiet) {
        throw "Blender step failed, see Saved\Art\$Log"
    }
}

Invoke-Step "mannequin" {
    $src = Join-Path $Engine "Templates\TemplateResources\High\Characters\Content\Mannequins"
    $dst = Join-Path $Proj "Content\Characters\Mannequins"
    if (-not (Test-Path $dst)) {
        New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
        Copy-Item -Recurse $src $dst
    }
    Invoke-UnrealPython (Join-Path $PSScriptRoot "Unreal\export_mannequin.py") "export_mannequin.log"
}

Invoke-Step "k7" {
    Invoke-Blender (Join-Path $PSScriptRoot "Blender\build_k7_carbine.py") "k7.log" @("--out", (Join-Path $Art "k7_carbine"), "--bake")
    Invoke-UnrealPython (Join-Path $PSScriptRoot "Unreal\import_art.py") "import_art.log"
}

Invoke-Step "soldier" {
    Invoke-Blender (Join-Path $PSScriptRoot "Blender\build_soldier.py") "soldier.log" @(
        "--manny", (Join-Path $Art "mannequin\SKM_Manny_Simple.fbx"), "--out", (Join-Path $Art "soldier"), "--tex", "2048")
    Invoke-UnrealPython (Join-Path $PSScriptRoot "Unreal\import_soldier.py") "import_soldier.log" -Render
}

Invoke-Step "ui" {
    Invoke-UnrealPython (Join-Path $PSScriptRoot "Unreal\make_ui_materials.py") "make_ui.log" -Render
}

Write-Host "Art rebuilt. Launch with build-and-play.bat or Tools\record-test.ps1."
