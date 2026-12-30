<#
.SYNOPSIS
    Read-only preflight and environment status check for TalkToMe development.

.DESCRIPTION
    Inspects running TalkToMe processes, installed binary version, Debug build freshness,
    .NET SDK version, latest runtime diagnostics log, and docs/.dev/skills layout.
    Does not start, stop, or modify any processes or files.

.EXAMPLE
    & .\.github\skills\talk-to-me\scripts\dev-status.ps1

.EXAMPLE
    & .\.github\skills\talk-to-me\scripts\dev-status.ps1 -Json
#>
[CmdletBinding()]
param(
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
$debugExe = Join-Path $repoRoot 'src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe'
$installedExe = Join-Path $env:LOCALAPPDATA 'Programs\TalkToMe\TalkToMe.App.exe'
$diagnosticsDir = Join-Path $env:LOCALAPPDATA 'TalkToMe\Diagnostics'

$runningProcesses = @(
    Get-Process -Name 'TalkToMe*' -ErrorAction SilentlyContinue | ForEach-Object {
        $procPath = $null
        try { $procPath = $_.Path } catch { $procPath = '<inaccessible>' }
        [ordered]@{
            Id         = $_.Id
            Name       = $_.ProcessName
            Responding = $_.Responding
            Path       = $procPath
        }
    }
)

$installedInfo = if (Test-Path $installedExe) {
    $item = Get-Item $installedExe
    [ordered]@{
        Exists         = $true
        Path           = $installedExe
        FileVersion    = $item.VersionInfo.FileVersion
        ProductVersion = $item.VersionInfo.ProductVersion
        LastWriteTime  = $item.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    }
} else {
    [ordered]@{ Exists = $false; Path = $installedExe }
}

$debugInfo = if (Test-Path $debugExe) {
    $item = Get-Item $debugExe
    [ordered]@{
        Exists        = $true
        Path          = $debugExe
        LastWriteTime = $item.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    }
} else {
    [ordered]@{ Exists = $false; Path = $debugExe }
}

$dotnetVersion = try {
    (& dotnet --version 2>$null | Select-Object -First 1).Trim()
} catch {
    '<not found>'
}

$latestLog = if (Test-Path $diagnosticsDir) {
    $logFile = Get-ChildItem -Path $diagnosticsDir -Filter 'runtime-*.jsonl' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1
    if ($logFile) {
        [ordered]@{
            Path          = $logFile.FullName
            SizeBytes     = $logFile.Length
            LastWriteTime = $logFile.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
        }
    } else { $null }
} else { $null }

$docsFiles = @(Get-ChildItem -Path (Join-Path $repoRoot 'docs') -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name)
$devFiles = @(Get-ChildItem -Path (Join-Path $repoRoot '.dev') -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name)
$skills = @(Get-ChildItem -Path (Join-Path $repoRoot '.github\skills') -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name)

$status = [ordered]@{
    RepositoryRoot   = $repoRoot
    DotNetSdk        = $dotnetVersion
    RunningProcesses = $runningProcesses
    InstalledBinary  = $installedInfo
    DebugBinary      = $debugInfo
    LatestLog        = $latestLog
    Skills           = $skills
    DocsTopLevel     = $docsFiles
    DevFiles         = $devFiles
}

if ($Json) {
    $status | ConvertTo-Json -Depth 5
    exit 0
}

Write-Host "=== TalkToMe Dev Status ===" -ForegroundColor Cyan
Write-Host "Repo root      : $($status.RepositoryRoot)"
Write-Host ".NET SDK       : $($status.DotNetSdk)"
Write-Host "Skills         : $($skills -join ', ')"
Write-Host ""

Write-Host "Running TalkToMe processes ($($runningProcesses.Count)):" -ForegroundColor Yellow
if ($runningProcesses.Count -eq 0) {
    Write-Host "  (none)"
} else {
    foreach ($p in $runningProcesses) {
        Write-Host "  PID=$($p.Id) Name=$($p.Name) Responding=$($p.Responding) Path=$($p.Path)"
    }
}
Write-Host ""

Write-Host "Installed binary:" -ForegroundColor Yellow
if ($installedInfo.Exists) {
    Write-Host "  Version=$($installedInfo.ProductVersion) (File=$($installedInfo.FileVersion)) Modified=$($installedInfo.LastWriteTime)"
    Write-Host "  Path=$($installedInfo.Path)"
} else {
    Write-Host "  Not installed at $($installedInfo.Path)"
}

Write-Host "Debug binary:" -ForegroundColor Yellow
if ($debugInfo.Exists) {
    Write-Host "  Modified=$($debugInfo.LastWriteTime) Path=$($debugInfo.Path)"
} else {
    Write-Host "  Not built yet ($($debugInfo.Path))"
}

Write-Host "Latest diagnostics log:" -ForegroundColor Yellow
if ($latestLog) {
    Write-Host "  $($latestLog.Path) ($($latestLog.SizeBytes) bytes, $($latestLog.LastWriteTime))"
} else {
    Write-Host "  (none found under $diagnosticsDir)"
}

Write-Host ""
Write-Host "docs/ files ($($docsFiles.Count)): $($docsFiles -join ', ')"
Write-Host ".dev/ files ($($devFiles.Count)): $($devFiles -join ', ')"
