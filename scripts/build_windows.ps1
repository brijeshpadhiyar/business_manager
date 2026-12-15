<#
.SYNOPSIS
    Automated Windows (.exe) build & release packaging for StitchFlow.

.DESCRIPTION
    Builds StitchFlow Windows executable using `lib/main.dart` and `config/prod.local.json`
    in `release` (default), `debug`, or `profile` mode, copies the full runnable bundle
    (StitchFlow.exe + DLLs + data/) into `build/releases/prod/windows/`, and creates a
    distributable .zip archive.

.USAGE
    powershell -ExecutionPolicy Bypass -File .\scripts\build_windows.ps1
    powershell -ExecutionPolicy Bypass -File .\scripts\build_windows.ps1 debug
#>

param(
    [Parameter(Position = 0)]
    [string]$Mode = "release"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ModeNorm = $Mode.Trim().ToLowerInvariant()
if ($ModeNorm -notin @("release", "debug", "profile")) {
    Write-Host "[ERROR] Invalid build mode '$Mode'. Supported modes: 'release', 'debug', 'profile'." -ForegroundColor Red
    exit 1
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] 'flutter' was not found on PATH. Install Flutter SDK and add it to PATH." -ForegroundColor Red
    exit 1
}

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $ProjectRoot

try {
    $TargetFile = "lib/main.dart"
    $ConfigFile = "config/prod.local.json"

    if (-not (Test-Path $TargetFile)) {
        Write-Host "[ERROR] Missing entrypoint file: $TargetFile" -ForegroundColor Red
        exit 1
    }
    if (-not (Test-Path $ConfigFile)) {
        Write-Host "[ERROR] Missing config file: $ConfigFile" -ForegroundColor Red
        Write-Host "Copy config/prod.example.json to config/prod.local.json and fill in your credentials." -ForegroundColor Yellow
        exit 1
    }

    $ModeFolder = switch ($ModeNorm) {
        "release" { "Release" }
        "debug" { "Debug" }
        "profile" { "Profile" }
    }
    $RunnerDir = Join-Path $ProjectRoot "build\windows\x64\runner\$ModeFolder"
    $ExpectedExe = Join-Path $RunnerDir "StitchFlow.exe"

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host " StitchFlow Windows (.exe) Build" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host " Build Mode : $ModeNorm"
    Write-Host " Entrypoint : $TargetFile"
    Write-Host " Config     : $ConfigFile"
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host ""

    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $buildArgs = @(
        "build", "windows",
        "--$ModeNorm",
        "-t", $TargetFile,
        "--dart-define-from-file=$ConfigFile"
    )
    Write-Host "Running: flutter $($buildArgs -join ' ')" -ForegroundColor Yellow
    & flutter @buildArgs
    $buildExitCode = $LASTEXITCODE
    $stopwatch.Stop()

    if ($buildExitCode -ne 0) {
        Write-Host ""
        Write-Host "[ERROR] Windows build failed with exit code $buildExitCode." -ForegroundColor Red
        exit $buildExitCode
    }

    if (-not (Test-Path $ExpectedExe) -or (Get-Item $ExpectedExe).Length -le 0) {
        Write-Host "[ERROR] Expected executable not found or empty: $ExpectedExe" -ForegroundColor Red
        exit 1
    }

    $OutputRoot = Join-Path $ProjectRoot "build\releases\prod\windows"
    if (-not (Test-Path $OutputRoot)) {
        New-Item -ItemType Directory -Force -Path $OutputRoot | Out-Null
    }

    $istZone = [System.TimeZoneInfo]::FindSystemTimeZoneById("India Standard Time")
    $istNow = [System.TimeZoneInfo]::ConvertTimeFromUtc([DateTime]::UtcNow, $istZone)
    $timestamp = $istNow.ToString("yyyyMMdd_HHmmss")
    $modeSuffix = if ($ModeNorm -eq "release") { "" } else { "_$ModeNorm" }
    $bundleName = "StitchFlow_${timestamp}${modeSuffix}_windows"

    $destDir = Join-Path $OutputRoot $bundleName
    $counter = 1
    while (Test-Path $destDir) {
        $suffix = $counter.ToString("D2")
        $destDir = Join-Path $OutputRoot "${bundleName}_${suffix}"
        $counter++
    }

    New-Item -ItemType Directory -Force -Path $destDir | Out-Null
    Copy-Item -Path (Join-Path $RunnerDir "*") -Destination $destDir -Recurse -Force

    $zipPath = "$destDir.zip"
    Compress-Archive -Path (Join-Path $destDir "*") -DestinationPath $zipPath -Force

    $destExe = Get-Item (Join-Path $destDir "StitchFlow.exe")
    $zipItem = Get-Item $zipPath
    $durationSec = [Math]::Round($stopwatch.Elapsed.TotalSeconds, 1)
    $zipSizeMb = [Math]::Round($zipItem.Length / 1MB, 2)

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Green
    Write-Host " WINDOWS BUILD SUCCEEDED" -ForegroundColor Green
    Write-Host "==================================================" -ForegroundColor Green
    Write-Host " Mode           : $ModeNorm"
    Write-Host " Timestamp (IST): $($istNow.ToString('yyyy-MM-dd HH:mm:ss')) IST"
    Write-Host " Duration       : ${durationSec}s"
    Write-Host " Bundle Folder  : $destDir"
    Write-Host " Executable     : $($destExe.FullName)"
    Write-Host " Portable Zip   : $zipPath (${zipSizeMb} MB)"
    Write-Host "==================================================" -ForegroundColor Green
    Write-Host ""
    exit 0
}
finally {
    Pop-Location
}
