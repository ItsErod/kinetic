#requires -Version 5.1
param()
$ErrorActionPreference = 'Stop'
$Remote = 'erod@kinetic-worker-a0e5.tailce0fe0.ts.net'
$Pipeline = 'C:\Users\ethan\kinetic-refs\pipeline'
$Inbox = 'C:\Users\ethan\kinetic-refs\gallery-inbox'
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Mutex = New-Object System.Threading.Mutex($false, 'Global\KINETICPlaytestPull')
$Acquired = $false

function Write-PullLog([string]$Message) {
    $Line = (Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz') + ' ' + $Message + [Environment]::NewLine
    [System.IO.File]::AppendAllText((Join-Path $Pipeline 'playtest-pull.log'), $Line, $Utf8)
}

function Invoke-Transfer([string]$Program, [string[]]$Arguments, [int]$TimeoutSeconds = 90) {
    # Arguments contain only fixed options, validated ids, and fixed paths without quotes.
    # Start-Process uses hidden windows on Windows PowerShell 5.1.
    $Stdout = Join-Path $Pipeline 'playtest-pull.stdout.tmp'
    $Stderr = Join-Path $Pipeline 'playtest-pull.stderr.tmp'
    $Quoted = @($Arguments | ForEach-Object { '"' + $_.Replace('"', '\"') + '"' })
    $Process = Start-Process -FilePath $Program -ArgumentList ($Quoted -join ' ') -WindowStyle Hidden -PassThru -RedirectStandardOutput $Stdout -RedirectStandardError $Stderr
    if (-not $Process.WaitForExit($TimeoutSeconds * 1000)) {
        $Process.Kill()
        $Process.WaitForExit()
        return @{ Code = 124; Output = '' }
    }
    # Refresh ExitCode after WaitForExit for .NET Process on PowerShell 5.1.
    $Process.Refresh()
    return @{ Code = $Process.ExitCode; Output = [System.IO.File]::ReadAllText($Stdout) }
}

try {
    try { $Acquired = $Mutex.WaitOne(0) } catch [System.Threading.AbandonedMutexException] { $Acquired = $true }
    if (-not $Acquired) { exit 0 }
    [System.IO.Directory]::CreateDirectory($Pipeline) | Out-Null
    [System.IO.Directory]::CreateDirectory($Inbox) | Out-Null
    $Options = @('-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ConnectionAttempts=1', '-o', 'ServerAliveInterval=10', '-o', 'ServerAliveCountMax=2', '-o', 'StrictHostKeyChecking=yes')
    # Single quotes in the remote command avoid Windows command-line quote ambiguity.
    $ListCommand = 'find ~/kinetic-worker/playtest-outbox -mindepth 2 -maxdepth 2 -type f -name meta.json -printf ''%h\n'''
    $Listing = Invoke-Transfer 'ssh.exe' ($Options + @($Remote, $ListCommand)) 25
    if ($Listing.Code -ne 0) { exit 0 }
    $StateFile = Join-Path $Pipeline 'playtest-pulled.txt'
    $Pulled = New-Object 'System.Collections.Generic.HashSet[string]'
    if (Test-Path -LiteralPath $StateFile) {
        foreach ($Line in [System.IO.File]::ReadAllLines($StateFile)) { [void]$Pulled.Add($Line.Trim()) }
    }
    foreach ($RemotePath in ($Listing.Output -split '\r?\n')) {
        if (-not $RemotePath) { continue }
        $Id = ($RemotePath.Trim() -split '/')[-1]
        if ($Id -notmatch '^pt-[A-Za-z0-9_.-]{1,77}$' -or $Id.Length -gt 80 -or $Pulled.Contains($Id)) { continue }
        $Destination = Join-Path $Inbox $Id
        # Validate the resolved lexical path before creating or writing anything.
        $FullDestination = [System.IO.Path]::GetFullPath($Destination)
        if (-not $FullDestination.StartsWith($Inbox + '\', [System.StringComparison]::OrdinalIgnoreCase)) { continue }
        [System.IO.Directory]::CreateDirectory($Destination) | Out-Null
        if ((Get-Item -LiteralPath $Destination).Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
            Write-PullLog "SKIP $Id destination is a reparse point"
            continue
        }
        $Success = $true
        foreach ($File in @('preview.webm', 'sheet.png', 'thumb.png', 'report.md', 'telemetry.json')) {
            $LocalFile = Join-Path $Destination $File
            if ((Test-Path -LiteralPath $LocalFile) -and ((Get-Item -LiteralPath $LocalFile).Attributes -band [System.IO.FileAttributes]::ReparsePoint)) { $Success = $false; break }
            $Source = $Remote + ':kinetic-worker/playtest-outbox/' + $Id + '/' + $File
            $Result = Invoke-Transfer 'scp.exe' ($Options + @($Source, $LocalFile))
            if ($Result.Code -ne 0 -or -not (Test-Path -LiteralPath $LocalFile) -or (Get-Item -LiteralPath $LocalFile).Length -eq 0) { $Success = $false; break }
        }
        if (-not $Success) { Write-PullLog "RETRY $Id incomplete transfer"; continue }
        $MetaTemp = Join-Path $Pipeline ($Id + '.meta.tmp')
        $MetaSource = $Remote + ':kinetic-worker/playtest-outbox/' + $Id + '/meta.json'
        $Result = Invoke-Transfer 'scp.exe' ($Options + @($MetaSource, $MetaTemp))
        if ($Result.Code -ne 0) { Write-PullLog "RETRY $Id metadata transfer failed"; continue }
        try {
            $Meta = [System.IO.File]::ReadAllText($MetaTemp) | ConvertFrom-Json
            if ($Meta.id -ne $Id -or $Meta.kind -ne 'clip' -or $Meta.category -ne 'playtest') { throw 'Invalid metadata' }
            $FinalMeta = Join-Path $Destination 'meta.json'
            if ((Test-Path -LiteralPath $FinalMeta) -and ((Get-Item -LiteralPath $FinalMeta).Attributes -band [System.IO.FileAttributes]::ReparsePoint)) { throw 'Metadata destination is a reparse point' }
            # Commit marker is copied only after all five payloads were verified present.
            Move-Item -LiteralPath $MetaTemp -Destination $FinalMeta -Force
            [System.IO.File]::AppendAllText($StateFile, $Id + [Environment]::NewLine, $Utf8)
            [void]$Pulled.Add($Id)
            Write-PullLog "PULLED $Id"
        } catch { Write-PullLog "RETRY $Id metadata validation failed" }
    }
} catch {
    if (Test-Path -LiteralPath $Pipeline) {
        try { Write-PullLog 'Pull failed; will retry on next invocation' } catch { }
    }
} finally {
    if ($Acquired) { $Mutex.ReleaseMutex() }
    $Mutex.Dispose()
}
exit 0
