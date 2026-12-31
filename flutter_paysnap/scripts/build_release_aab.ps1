param(
  [string]$AdmobAppId = $env:ADMOB_APP_ID,
  [string]$AdmobBannerUnitId = $env:ADMOB_BANNER_UNIT_ID,
  [string]$AdmobRewardedUnitId = $env:ADMOB_REWARDED_UNIT_ID,
  [string]$AdmobInterstitialUnitId = $env:ADMOB_INTERSTITIAL_UNIT_ID,
  [string]$RevenueCatGoogleKey = $env:REVENUECAT_GOOGLE_KEY,
  [string]$IdSnapStoreUrl = $env:IDSNAP_STORE_URL,
  [string]$SpeakSpmStoreUrl = $env:SPEAKSPM_STORE_URL
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root

try {
  $keyProps = Join-Path $root 'android\key.properties'
  if (-not (Test-Path $keyProps)) {
    throw "Missing android\key.properties. Copy android\key.properties.example and configure your upload keystore first."
  }

  $required = @{
    'ADMOB_APP_ID'                = $AdmobAppId
    'ADMOB_BANNER_UNIT_ID'        = $AdmobBannerUnitId
    'ADMOB_REWARDED_UNIT_ID'      = $AdmobRewardedUnitId
    'ADMOB_INTERSTITIAL_UNIT_ID'  = $AdmobInterstitialUnitId
    'REVENUECAT_GOOGLE_KEY'       = $RevenueCatGoogleKey
  }

  foreach ($entry in $required.GetEnumerator()) {
    if ([string]::IsNullOrWhiteSpace($entry.Value)) {
      throw "Missing required production value: $($entry.Key). Pass via parameter or environment variable."
    }
    if ($entry.Value -match '3940256099942544') {
      throw "Refusing to build production AAB with Google TEST AdMob ID in $($entry.Key)."
    }
  }

  $dartDefines = @(
    "--dart-define=REVENUECAT_GOOGLE_KEY=$RevenueCatGoogleKey",
    "--dart-define=ADMOB_APP_ID=$AdmobAppId",
    "--dart-define=ADMOB_BANNER_UNIT_ID=$AdmobBannerUnitId",
    "--dart-define=ADMOB_REWARDED_UNIT_ID=$AdmobRewardedUnitId",
    "--dart-define=ADMOB_INTERSTITIAL_UNIT_ID=$AdmobInterstitialUnitId",
    "--dart-define=ALLOW_DEMO_BILLING=false"
  )

  if (-not [string]::IsNullOrWhiteSpace($IdSnapStoreUrl)) {
    $dartDefines += "--dart-define=IDSNAP_STORE_URL=$IdSnapStoreUrl"
  }
  if (-not [string]::IsNullOrWhiteSpace($SpeakSpmStoreUrl)) {
    $dartDefines += "--dart-define=SPEAKSPM_STORE_URL=$SpeakSpmStoreUrl"
  }

  Write-Host "Building signed production AAB for PaySnap MY..." -ForegroundColor Cyan
  $env:ORG_GRADLE_PROJECT_admobAppId = $AdmobAppId

  & flutter build appbundle --release @dartDefines
  if ($LASTEXITCODE -ne 0) {
    throw "flutter build appbundle failed with exit code $LASTEXITCODE"
  }

  $aab = Join-Path $root 'build\app\outputs\bundle\release\app-release.aab'
  if (Test-Path $aab) {
    $info = Get-Item $aab
    $hash = (Get-FileHash $aab -Algorithm SHA256).Hash
    Write-Host "SUCCESS: $aab ($($info.Length) bytes)" -ForegroundColor Green
    Write-Host "SHA-256: $hash" -ForegroundColor Green
  }
} finally {
  Pop-Location
}
