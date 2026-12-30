<#
.SYNOPSIS
Launches the installed TalkToMe application normally outside the test driver (no diagnostic flags),
verifies the visible ApplicationVersionText and responsive process via PID-scoped Windows UIA,
and leaves the application running for normal use unless -CloseAfter is specified.

.EXAMPLE
.\verify-installed-launch.ps1 -ExpectedVersion 1.0.22
.\verify-installed-launch.ps1 -ExpectedVersion 1.0.22 -ReuseRunning
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $ExpectedVersion,

    [Parameter()]
    [string] $EvidenceDirectory,

    [Parameter()]
    [string] $ExecutablePath = (Join-Path $env:LOCALAPPDATA 'Programs\TalkToMe\TalkToMe.App.exe'),

    [switch] $ReuseRunning,

    [switch] $CloseAfter
)

$ErrorActionPreference = 'Stop'
$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..\..'))
$resolvedExe = (Resolve-Path -LiteralPath $ExecutablePath).Path
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'

if ([string]::IsNullOrWhiteSpace($EvidenceDirectory)) {
    $EvidenceDirectory = Join-Path $repoRoot "artifacts\validation\normal-launch-$ExpectedVersion-$timestamp"
}
$evidenceRoot = [System.IO.Path]::GetFullPath($EvidenceDirectory)
if (Test-Path -LiteralPath $evidenceRoot) {
    throw "Evidence directory already exists: $evidenceRoot. Provide a new directory."
}

$running = @(Get-Process -Name 'TalkToMe.App' -ErrorAction SilentlyContinue)
$targetProcess = $null
$launchedByScript = $false

if ($running.Count -gt 0) {
    if ($ReuseRunning) {
        $targetProcess = $running | Where-Object { $_.Path -eq $resolvedExe } | Select-Object -First 1
        if (-not $targetProcess) {
            throw "TalkToMe.App is running from another path than $resolvedExe."
        }
        if ($targetProcess.MainWindowHandle -eq [IntPtr]::Zero) {
            Start-Process -FilePath $resolvedExe -ArgumentList '--show-window' | Out-Null
        }
    }
    else {
        $ids = ($running.Id -join ', ')
        throw "TalkToMe.App is already running (PID: $ids). Stop it first or pass -ReuseRunning to inspect the live installed instance."
    }
}
else {
    $targetProcess = Start-Process -FilePath $resolvedExe -ArgumentList '--show-window' -PassThru
    $launchedByScript = $true
}

New-Item -ItemType Directory -Path $evidenceRoot -Force | Out-Null
$scenarioPath = Join-Path $evidenceRoot 'normal-launch-scenario.json'
$uiaEvidenceDir = Join-Path $evidenceRoot 'uia'

$scenario = [ordered]@{
    timeoutSeconds = 20
    requiresPaidService = $false
    application = [ordered]@{
        windowAutomationId = 'MainWindow'
        stopOwnedProcess = $false
    }
    steps = @(
        [ordered]@{
            action = 'wait'
            automationId = 'ApplicationVersionText'
            nameContains = $ExpectedVersion
        },
        [ordered]@{
            action = 'assert'
            automationId = 'StartRecordingButton'
            enabled = $true
        },
        [ordered]@{
            action = 'capture'
            windowAutomationId = 'MainWindow'
        }
    )
}
$scenario | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $scenarioPath -Encoding utf8

$invokeUia = Join-Path $repoRoot '.github\skills\windows-uia\scripts\invoke-uia.ps1'
& $invokeUia -Action Run -ProcessId $targetProcess.Id -ScenarioPath $scenarioPath -EvidenceDirectory $uiaEvidenceDir -Screenshots | Out-Null

$liveProcess = Get-Process -Id $targetProcess.Id -ErrorAction SilentlyContinue
if (-not $liveProcess -or $liveProcess.HasExited) {
    throw "Installed TalkToMe.App (PID $($targetProcess.Id)) exited unexpectedly during normal-launch verification."
}

$responding = $liveProcess.Responding
$screenshots = @(Get-ChildItem -LiteralPath $uiaEvidenceDir -Filter '*.png' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName)

if ($CloseAfter -and $launchedByScript) {
    $liveProcess | Stop-Process -Force
    $liveProcess | Wait-Process -Timeout 10 -ErrorAction SilentlyContinue
}

[pscustomobject]@{
    Executable = $resolvedExe
    ProcessId = $targetProcess.Id
    LaunchedByScript = $launchedByScript
    Responding = $responding
    ExpectedVersion = $ExpectedVersion
    LeftRunning = (-not ($CloseAfter -and $launchedByScript))
    EvidenceDirectory = $uiaEvidenceDir
    Screenshots = $screenshots
}
