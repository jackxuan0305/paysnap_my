param(
    [string]$AdmobAppId = $env:ADMOB_APP_ID,
    [string]$RevenueCatGoogleKey = $env:REVENUECAT_GOOGLE_KEY,
    [string]$AdmobBannerUnitId = $env:ADMOB_BANNER_UNIT_ID,
    [string]$AdmobRewardedUnitId = $env:ADMOB_REWARDED_UNIT_ID,
    [string]$AdmobInterstitialUnitId = $env:ADMOB_INTERSTITIAL_UNIT_ID,
    [switch]$AllowTestAdmobAppId,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Push-Location $scriptDir
try {
    $errors = New-Object System.Collections.Generic.List[string]

    if ([string]::IsNullOrWhiteSpace($RevenueCatGoogleKey)) {
        $errors.Add("REVENUECAT_GOOGLE_KEY is missing.")
    }
    if ([string]::IsNullOrWhiteSpace($AdmobAppId) -or ($AdmobAppId -match "^ca-app-pub-3940256099942544~" -and -not $AllowTestAdmobAppId)) {
        $errors.Add("ADMOB_APP_ID is missing or still a Google TEST App ID.")
    }
    if ([string]::IsNullOrWhiteSpace($AdmobBannerUnitId) -or $AdmobBannerUnitId -match "^ca-app-pub-3940256099942544/") {
        $errors.Add("ADMOB_BANNER_UNIT_ID is missing or still a Google TEST ID.")
    }
    if ([string]::IsNullOrWhiteSpace($AdmobRewardedUnitId) -or $AdmobRewardedUnitId -match "^ca-app-pub-3940256099942544/") {
        $errors.Add("ADMOB_REWARDED_UNIT_ID is missing or still a Google TEST ID.")
    }
    if ([string]::IsNullOrWhiteSpace($AdmobInterstitialUnitId) -or $AdmobInterstitialUnitId -match "^ca-app-pub-3940256099942544/") {
        $errors.Add("ADMOB_INTERSTITIAL_UNIT_ID is missing or still a Google TEST ID.")
    }
    if (-not (Test-Path (Join-Path $scriptDir "android\key.properties"))) {
        $errors.Add("Missing android/key.properties.")
    }

    if ($errors.Count -gt 0) {
        Write-Host "Release pre-flight check FAILED:" -ForegroundColor Red
        foreach ($e in $errors) { Write-Host "  - $e" -ForegroundColor Red }
        exit 1
    }

    $buildArgs = @(
        "build", "appbundle", "--release",
        "--obfuscate",
        "--split-debug-info=build/symbols",
        "--dart-define=REVENUECAT_GOOGLE_KEY=$RevenueCatGoogleKey",
        "--dart-define=ADMOB_APP_ID=$AdmobAppId",
        "--dart-define=ADMOB_BANNER_UNIT_ID=$AdmobBannerUnitId",
        "--dart-define=ADMOB_REWARDED_UNIT_ID=$AdmobRewardedUnitId",
        "--dart-define=ADMOB_INTERSTITIAL_UNIT_ID=$AdmobInterstitialUnitId",
        "--dart-define=ALLOW_DEMO_BILLING=false"
    )

    if ($DryRun) {
        Write-Host "[DryRun] flutter $($buildArgs -join ' ')" -ForegroundColor Cyan
        exit 0
    }

    & flutter @buildArgs
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
