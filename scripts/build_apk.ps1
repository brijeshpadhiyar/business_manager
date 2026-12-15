<#
.SYNOPSIS
    Automated Android APK build & timestamped release packaging for StitchFlow.

.DESCRIPTION
    Builds the single-flavor StitchFlow Android APK (`com.brijesh.stitchflow`) using
    `lib/main.dart` and `config/prod.local.json` in `release` (default) or `debug` mode,
    then copies and renames the generated APK into `build/releases/prod/` using an
    Asia/Kolkata (IST) timestamp without ever overwriting previous APKs.

.USAGE
    .\build_apk.bat
    .\build_apk.bat debug
    .\build_apk.bat release -AllowDebugSigning
#>

param(
    [Parameter(Position = 0)]
    [string]$Mode = "release",

    [Parameter()]
    [switch]$AllowDebugSigning
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ModeNorm = $Mode.Trim().ToLowerInvariant()
if ($ModeNorm -notin @("release", "debug")) {
    Write-Host "[ERROR] Invalid build mode '$Mode'. Supported modes: 'release', 'debug'." -ForegroundColor Red
    Write-Host "Usage: .\build_apk.bat [release|debug] [-AllowDebugSigning]" -ForegroundColor Yellow
    exit 1
}

$flutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
if (-not $flutterCmd) {
    Write-Host "[ERROR] 'flutter' was not found on PATH. Install Flutter SDK and add it to PATH." -ForegroundColor Red
    exit 1
}

$ProjectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $ProjectRoot

try {
    $TargetFile = "lib/main.dart"
    $ConfigFile = "config/prod.local.json"
    $AppId = "com.brijesh.stitchflow"

    if (-not (Test-Path $TargetFile)) {
        Write-Host "[ERROR] Missing entrypoint file: $TargetFile" -ForegroundColor Red
        exit 1
    }
    if (-not (Test-Path $ConfigFile)) {
        Write-Host "[ERROR] Missing config file: $ConfigFile" -ForegroundColor Red
        Write-Host "Copy config/prod.example.json to config/prod.local.json and fill in your credentials." -ForegroundColor Yellow
        exit 1
    }

    $KeyPropsFile = Join-Path $ProjectRoot "android\key.properties"
    $HasKeyProps = Test-Path $KeyPropsFile
    if ($ModeNorm -eq "release" -and -not $HasKeyProps -and -not $AllowDebugSigning) {
        Write-Host ""
        Write-Host "[ERROR] Missing android/key.properties for release signing." -ForegroundColor Red
        Write-Host "Create android/key.properties (see android/key.properties.example), or pass -AllowDebugSigning for a local QA release APK." -ForegroundColor Yellow
        exit 1
    }

    $SigningLabel = if ($ModeNorm -eq "debug") {
        "debug"
    } elseif ($HasKeyProps) {
        "release (android/key.properties)"
    } else {
        "debug (AllowDebugSigning fallback - local QA only)"
    }

    $ExpectedSourceApk = Join-Path $ProjectRoot "build\app\outputs\flutter-apk\app-$ModeNorm.apk"

    if (Test-Path $ExpectedSourceApk) {
        Remove-Item -Force $ExpectedSourceApk
    }

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host " StitchFlow Android APK Build" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host " Application ID : $AppId"
    Write-Host " Build Mode     : $ModeNorm"
    Write-Host " Signing        : $SigningLabel"
    Write-Host " Entrypoint     : $TargetFile"
    Write-Host " Config         : $ConfigFile"
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host ""

    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

    $buildArgs = @(
        "build", "apk",
        "--$ModeNorm",
        "-t", $TargetFile,
        "--dart-define-from-file=$ConfigFile"
    )
    if ($AllowDebugSigning -and -not $HasKeyProps) {
        $buildArgs += "--dart-define=ALLOW_DEBUG_SIGNING=true"
    }
    Write-Host "Running: flutter $($buildArgs -join ' ')" -ForegroundColor Yellow
    & flutter @buildArgs
    $buildExitCode = $LASTEXITCODE
    $stopwatch.Stop()

    if ($buildExitCode -ne 0) {
        Write-Host ""
        Write-Host "[ERROR] Flutter build failed with exit code $buildExitCode. No APK was copied." -ForegroundColor Red
        exit $buildExitCode
    }

    if (-not (Test-Path $ExpectedSourceApk)) {
        Write-Host "[ERROR] Expected APK not found at: $ExpectedSourceApk" -ForegroundColor Red
        exit 1
    }
    $sourceItem = Get-Item $ExpectedSourceApk
    if ($sourceItem.Length -le 0) {
        Write-Host "[ERROR] Generated APK is empty (0 bytes): $ExpectedSourceApk" -ForegroundColor Red
        exit 1
    }

    $OutputDir = Join-Path $ProjectRoot "build\releases\prod"
    if (-not (Test-Path $OutputDir)) {
        New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
    }

    $istZone = [System.TimeZoneInfo]::FindSystemTimeZoneById("India Standard Time")
    $istNow = [System.TimeZoneInfo]::ConvertTimeFromUtc([DateTime]::UtcNow, $istZone)
    $timestamp = $istNow.ToString("yyyyMMdd_HHmmss")

    $modeSuffix = if ($ModeNorm -eq "debug") { "_debug" } else { "" }
    $baseName = "StitchFlow_${timestamp}${modeSuffix}"
    $destPath = Join-Path $OutputDir "$baseName.apk"

    $counter = 1
    while (Test-Path $destPath) {
        $suffix = $counter.ToString("D2")
        $destPath = Join-Path $OutputDir "${baseName}_${suffix}.apk"
        $counter++
    }

    Copy-Item -Path $ExpectedSourceApk -Destination $destPath -Force

    if (-not (Test-Path $destPath)) {
        Write-Host "[ERROR] Failed to copy APK to: $destPath" -ForegroundColor Red
        exit 1
    }
    $destItem = Get-Item $destPath
    if ($destItem.Length -le 0 -or $destItem.Length -ne $sourceItem.Length) {
        Write-Host "[ERROR] Copied APK integrity check failed (size mismatch)." -ForegroundColor Red
        exit 1
    }

    $sizeMb = [Math]::Round($destItem.Length / 1MB, 2)
    $durationSec = [Math]::Round($stopwatch.Elapsed.TotalSeconds, 1)

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Green
    Write-Host " BUILD SUCCEEDED" -ForegroundColor Green
    Write-Host "==================================================" -ForegroundColor Green
    Write-Host " Application ID : $AppId"
    Write-Host " Mode           : $ModeNorm"
    Write-Host " Timestamp (IST): $($istNow.ToString('yyyy-MM-dd HH:mm:ss')) IST"
    Write-Host " Duration       : ${durationSec}s"
    Write-Host " APK Size       : ${sizeMb} MB ($($destItem.Length) bytes)"
    Write-Host " Output Path    : $destPath"
    Write-Host "==================================================" -ForegroundColor Green
    Write-Host ""
    exit 0
}
finally {
    Pop-Location
}
