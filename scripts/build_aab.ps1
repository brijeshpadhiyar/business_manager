<#
.SYNOPSIS
    Automated Android App Bundle (.aab) build & release packaging for StitchFlow.

.DESCRIPTION
    Builds the single-flavor StitchFlow Android App Bundle (`com.brijesh.stitchflow`)
    using `lib/main.dart` and `config/prod.local.json`, then copies the timestamped
    `.aab` into `build/releases/prod/`.

.USAGE
    powershell -ExecutionPolicy Bypass -File .\scripts\build_aab.ps1
    powershell -ExecutionPolicy Bypass -File .\scripts\build_aab.ps1 release
#>

param(
    [Parameter(Position = 0)]
    [string]$Mode = "release"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ModeNorm = $Mode.Trim().ToLowerInvariant()
if ($ModeNorm -notin @("release", "debug")) {
    Write-Host "[ERROR] Invalid build mode '$Mode'. Supported modes: 'release', 'debug'." -ForegroundColor Red
    exit 1
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] 'flutter' was not found on PATH." -ForegroundColor Red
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

    $KeyPropsFile = Join-Path $ProjectRoot "android\key.properties"
    if ($ModeNorm -eq "release" -and -not (Test-Path $KeyPropsFile)) {
        Write-Host "[ERROR] Missing android/key.properties for Play Store release signing." -ForegroundColor Red
        Write-Host "Copy android/key.properties.example to android/key.properties and configure your upload keystore." -ForegroundColor Yellow
        exit 1
    }

    $ExpectedAab = Join-Path $ProjectRoot "build\app\outputs\bundle\${ModeNorm}\app-$ModeNorm.aab"
    if (Test-Path $ExpectedAab) {
        Remove-Item -Force $ExpectedAab
    }

    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $buildArgs = @(
        "build", "appbundle",
        "--$ModeNorm",
        "-t", $TargetFile,
        "--dart-define-from-file=$ConfigFile"
    )
    Write-Host "Running: flutter $($buildArgs -join ' ')" -ForegroundColor Yellow
    & flutter @buildArgs
    $buildExitCode = $LASTEXITCODE
    $stopwatch.Stop()

    if ($buildExitCode -ne 0) {
        Write-Host "[ERROR] App Bundle build failed with exit code $buildExitCode." -ForegroundColor Red
        exit $buildExitCode
    }

    if (-not (Test-Path $ExpectedAab) -or (Get-Item $ExpectedAab).Length -le 0) {
        Write-Host "[ERROR] Expected AAB not found or empty: $ExpectedAab" -ForegroundColor Red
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
    $destPath = Join-Path $OutputDir "StitchFlow_${timestamp}${modeSuffix}.aab"

    Copy-Item -Path $ExpectedAab -Destination $destPath -Force
    $destItem = Get-Item $destPath
    $sizeMb = [Math]::Round($destItem.Length / 1MB, 2)
    $durationSec = [Math]::Round($stopwatch.Elapsed.TotalSeconds, 1)

    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Green
    Write-Host " ANDROID AAB BUILD SUCCEEDED" -ForegroundColor Green
    Write-Host "==================================================" -ForegroundColor Green
    Write-Host " Mode        : $ModeNorm"
    Write-Host " Duration    : ${durationSec}s"
    Write-Host " Size        : ${sizeMb} MB"
    Write-Host " Output Path : $destPath"
    Write-Host "==================================================" -ForegroundColor Green
    Write-Host ""
    exit 0
}
finally {
    Pop-Location
}
