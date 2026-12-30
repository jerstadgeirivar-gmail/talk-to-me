<#
.SYNOPSIS
Single-command local Release build, self-contained publish, secret scan, Inno Setup compile, SHA-256 checksum, and silent local install for TalkToMe.

.EXAMPLE
.\build-and-install.ps1
.\build-and-install.ps1 -Version 1.0.23 -VerifyNormalLaunch
.\build-and-install.ps1 -Version 1.0.23 -BuildOnly
#>
[CmdletBinding()]
param(
    [Parameter()]
    [string] $Version,

    [switch] $BuildOnly,

    [switch] $VerifyNormalLaunch,

    [Parameter()]
    [string] $LogPath,

    [Parameter()]
    [string] $EvidenceDirectory
)

$ErrorActionPreference = 'Stop'
$repoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\..\..'))

function Parse-ThreePartVersion([string]$raw) {
    if ([string]::IsNullOrWhiteSpace($raw)) { return $null }
    if ($raw -match '(\d+)\.(\d+)\.(\d+)') {
        return [System.Version]::new([int]$Matches[1], [int]$Matches[2], [int]$Matches[3])
    }
    return $null
}

function Resolve-NextVersion([string]$root) {
    $candidates = [System.Collections.Generic.List[System.Version]]::new()

    $installedExe = Join-Path $env:LOCALAPPDATA 'Programs\TalkToMe\TalkToMe.App.exe'
    if (Test-Path -LiteralPath $installedExe -PathType Leaf) {
        $v = Parse-ThreePartVersion (Get-Item -LiteralPath $installedExe).VersionInfo.ProductVersion
        if ($v) { $candidates.Add($v) }
    }

    $tags = & git -C $root tag --list 2>$null
    foreach ($tag in $tags) {
        $v = Parse-ThreePartVersion $tag
        if ($v) { $candidates.Add($v) }
    }

    $installerDir = Join-Path $root 'artifacts\installer'
    if (Test-Path -LiteralPath $installerDir -PathType Container) {
        foreach ($file in (Get-ChildItem -LiteralPath $installerDir -Filter 'TalkToMe-Setup-*.sha256' -ErrorAction SilentlyContinue)) {
            $v = Parse-ThreePartVersion $file.Name
            if ($v) { $candidates.Add($v) }
        }
    }

    if ($candidates.Count -eq 0) {
        return '1.0.1'
    }

    $highest = $candidates | Sort-Object -Descending | Select-Object -First 1
    return "$($highest.Major).$($highest.Minor).$($highest.Build + 1)"
}

function Find-Iscc {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
        (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe')
    )
    $found = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
    if (-not $found) {
        throw "Inno Setup 6 compiler (ISCC.exe) was not found in standard paths. Install Inno Setup 6 (e.g. 'choco install innosetup --yes' or per-user installer)."
    }
    return $found
}

function Invoke-QuietStep([string]$label, [scriptblock]$action) {
    $output = & $action 2>&1
    if ($LASTEXITCODE -ne 0) {
        $joined = ($output | Out-String).Trim()
        throw "$label failed (exit code $LASTEXITCODE):`n$joined"
    }
}

if ([string]::IsNullOrWhiteSpace($Version)) {
    $Version = Resolve-NextVersion $repoRoot
}
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    throw "Version '$Version' must be a three-part numeric version (e.g. 1.0.23)."
}

$iscc = Find-Iscc
$publishDir = Join-Path $repoRoot 'artifacts\publish\win-x64'
$installerPath = Join-Path $repoRoot 'artifacts\installer\TalkToMe-Setup.exe'
$sha256Path = Join-Path $repoRoot "artifacts\installer\TalkToMe-Setup-$Version.sha256"
$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
if ([string]::IsNullOrWhiteSpace($LogPath)) {
    $LogPath = Join-Path $repoRoot "artifacts\validation\install-$Version-$timestamp.log"
}

Push-Location $repoRoot
try {
    if (Test-Path -LiteralPath $publishDir) {
        Remove-Item -LiteralPath $publishDir -Recurse -Force
    }

    Invoke-QuietStep 'Release solution build' {
        & dotnet build 'TalkToMe.sln' --configuration Release "-p:Version=$Version" --nologo --verbosity minimal
    }

    Invoke-QuietStep 'Self-contained win-x64 publish' {
        & dotnet publish 'src\TalkToMe.App\TalkToMe.App.csproj' `
            --configuration Release `
            --runtime win-x64 `
            --self-contained true `
            --output $publishDir `
            "-p:Version=$Version" `
            --nologo `
            --verbosity minimal
    }

    Invoke-QuietStep 'UiDriver build for package scan' {
        & dotnet build 'tools\TalkToMe.UiDriver\TalkToMe.UiDriver.csproj' --configuration Debug --nologo --verbosity quiet
    }

    $uiDriverDll = Join-Path $repoRoot 'tools\TalkToMe.UiDriver\bin\Debug\net10.0-windows\TalkToMe.UiDriver.dll'
    Invoke-QuietStep 'Package secret scan (--scan-package)' {
        & dotnet $uiDriverDll --scan-package $publishDir
    }

    Invoke-QuietStep 'Inno Setup compile' {
        & $iscc '/Q' "/DMyAppVersion=$Version" 'packaging\TalkToMe.iss'
    }

    if (-not (Test-Path -LiteralPath $installerPath -PathType Leaf)) {
        throw "Expected installer was not produced at $installerPath."
    }

    $hash = (Get-FileHash -LiteralPath $installerPath -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  TalkToMe-Setup.exe" | Set-Content -LiteralPath $sha256Path -Encoding ascii
    $installerBytes = (Get-Item -LiteralPath $installerPath).Length

    $installResult = $null
    $normalLaunchResult = $null

    if (-not $BuildOnly) {
        $installScript = Join-Path $PSScriptRoot 'install-local.ps1'
        $installResult = & $installScript `
            -InstallerPath $installerPath `
            -ExpectedVersion $Version `
            -LogPath $LogPath `
            -Sha256Path $sha256Path

        if ($VerifyNormalLaunch) {
            $verifyScript = Join-Path $PSScriptRoot 'verify-installed-launch.ps1'
            if ([string]::IsNullOrWhiteSpace($EvidenceDirectory)) {
                $EvidenceDirectory = Join-Path $repoRoot "artifacts\validation\normal-launch-$Version-$timestamp"
            }
            $normalLaunchResult = & $verifyScript `
                -ExpectedVersion $Version `
                -EvidenceDirectory $EvidenceDirectory
        }
    }

    [pscustomobject]@{
        Version = $Version
        IsccPath = $iscc
        PublishDirectory = $publishDir
        InstallerPath = $installerPath
        InstallerBytes = $installerBytes
        Sha256 = $hash
        Sha256Path = $sha256Path
        BuildOnly = $BuildOnly.IsPresent
        InstallResult = $installResult
        NormalLaunchResult = $normalLaunchResult
    } | ConvertTo-Json -Depth 6
}
finally {
    Pop-Location
}
