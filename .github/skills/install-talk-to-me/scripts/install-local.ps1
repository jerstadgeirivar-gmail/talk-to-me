<#
.SYNOPSIS
Stops TalkToMe, verifies mutex and optional SHA-256, installs silently, and verifies the installed binary.

.EXAMPLE
.\install-local.ps1 -InstallerPath .\artifacts\installer\TalkToMe-Setup.exe -ExpectedVersion 1.0.22 -LogPath .\artifacts\validation\install-1.0.22.log -Sha256Path .\artifacts\installer\TalkToMe-Setup-1.0.22.sha256
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $InstallerPath,

    [Parameter(Mandatory)]
    [string] $ExpectedVersion,

    [Parameter(Mandatory)]
    [string] $LogPath,

    [Parameter()]
    [string] $Sha256Path
)

$ErrorActionPreference = 'Stop'
$resolvedInstaller = (Resolve-Path -LiteralPath $InstallerPath).Path
$resolvedLog = [System.IO.Path]::GetFullPath($LogPath)
$installDirectory = Join-Path $env:LOCALAPPDATA 'Programs\TalkToMe'
$installedExecutable = Join-Path $installDirectory 'TalkToMe.App.exe'

$sha256Verified = $false
if (-not [string]::IsNullOrWhiteSpace($Sha256Path)) {
    $resolvedSha256Path = (Resolve-Path -LiteralPath $Sha256Path).Path
    $expectedHash = ((Get-Content -LiteralPath $resolvedSha256Path -Raw).Trim() -split '\s+')[0].ToLowerInvariant()
    $actualHash = (Get-FileHash -LiteralPath $resolvedInstaller -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualHash -ne $expectedHash) {
        throw "Installer SHA-256 mismatch. Expected '$expectedHash' from $resolvedSha256Path, got '$actualHash'."
    }
    $sha256Verified = $true
}

$running = Get-Process -Name 'TalkToMe.App' -ErrorAction SilentlyContinue
if ($running) {
    $running | Stop-Process -Force
    $running | Wait-Process -Timeout 15 -ErrorAction SilentlyContinue
}

$remaining = Get-Process -Name 'TalkToMe.App' -ErrorAction SilentlyContinue
if ($remaining) {
    $ids = ($remaining.Id -join ', ')
    throw "TalkToMe.App is still running after termination (PID: $ids)."
}

$mutexName = 'Local\TalkToMe.Application.Mutex'
$existingMutex = $null
if ([System.Threading.Mutex]::TryOpenExisting($mutexName, [ref]$existingMutex)) {
    if ($existingMutex) { $existingMutex.Dispose() }
    throw "Single-instance mutex '$mutexName' is still held after stopping TalkToMe.App."
}

$logDirectory = Split-Path -Parent $resolvedLog
New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
$arguments = @(
    '/VERYSILENT'
    '/SUPPRESSMSGBOXES'
    '/NORESTART'
    '/SP-'
    '/CLOSEAPPLICATIONS'
    "/DIR=$installDirectory"
    "/LOG=$resolvedLog"
)
$installer = Start-Process -FilePath $resolvedInstaller -ArgumentList $arguments -Wait -PassThru
if ($installer.ExitCode -ne 0) {
    throw "TalkToMe installer exited with code $($installer.ExitCode). See $resolvedLog."
}

if (-not (Test-Path -LiteralPath $installedExecutable -PathType Leaf)) {
    throw "Installed executable was not found at $installedExecutable."
}

$actualVersion = (Get-Item -LiteralPath $installedExecutable).VersionInfo.ProductVersion
$escapedExpected = [regex]::Escape($ExpectedVersion)
if ($actualVersion -notmatch "^$escapedExpected(\.|\+|$)") {
    throw "Installed version '$actualVersion' does not match expected version '$ExpectedVersion'."
}

$logWarnings = @()
if (Test-Path -LiteralPath $resolvedLog -PathType Leaf) {
    $logWarnings = @(
        Get-Content -LiteralPath $resolvedLog |
            Where-Object {
                $_ -match '(?i)\b(error|failed|access is denied|unable to|restart required)\b' -and
                $_ -notmatch '(?i)Need to restart Windows\?\s*No' -and
                $_ -notmatch '(?i)Setup process exited with exit code 0x0'
            }
    )
}

[pscustomobject]@{
    Executable = $installedExecutable
    Version = $actualVersion
    InstallLog = $resolvedLog
    PriorProcessesStopped = $true
    MutexFreeBeforeInstall = $true
    Sha256Verified = $sha256Verified
    LogWarningCount = $logWarnings.Count
    LogWarnings = $logWarnings
}