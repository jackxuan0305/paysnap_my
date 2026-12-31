# PaySnap MY

Offline Malaysia **Net Salary (EPF/SOCSO/EIS/PCB)**, **Bank DSR Check**, and **Home/Car Loan** calculator — zero backend, clean Navy + Emerald UI, natural monetization (Banner + Rewarded Ad PDF Export + one-time Lifetime PRO).

## Architecture

Built with the zero-backend scaffold from `idsnap_my` and reusing tax brackets, PDF fonts (`Roboto` + `TaxSnap-NotoSC`), and visual identity from `lhdn_einvoice` (**TaxSnap MY**):

```text
paysnap_my/
├── flutter_paysnap/              # Flutter app (com.jxdigital.paysnap)
│   ├── assets/
│   │   ├── fonts/                # Roboto-Regular, Roboto-Bold, TaxSnap-NotoSC-Regular (CJK PDF)
│   │   └── lang/                 # en.json, ms.json, zh.json
│   ├── lib/
│   │   ├── core/                 # AppConfig, AppColors, formatters
│   │   ├── data/                 # Official PERKESO SOCSO & EIS wage-bracket table (RM6,000 cap)
│   │   ├── models/               # Salary, DSR, Loan & SavedScenario models
│   │   ├── providers/            # AppProvider (4-tab state + Salary → DSR handoff)
│   │   ├── services/             # PayCalculator, AdService, BillingService, ScenarioStorage, PdfExportService
│   │   └── views/                # Salary, DSR Check, Loan, Compare & Export + CustomPainter charts
│   └── test/                     # Unit tests for all formulas & statutory caps
└── README.md
```

## Quick Start

```powershell
cd flutter_paysnap
flutter pub get
flutter test
flutter run
```

## Release Notes

- Replace Google's official test AdMob App ID in `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist` before store release.
- Supply production keys via `--dart-define`:
  - `REVENUECAT_GOOGLE_KEY` / `REVENUECAT_APPLE_KEY`
  - `ADMOB_BANNER_UNIT_ID` / `ADMOB_REWARDED_UNIT_ID`
  - `PRIVACY_POLICY_URL` / `TERMS_OF_SERVICE_URL`
- Free tier: Banner ad + 2 saved scenarios + watch 1 rewarded ad to export PDF.
- Lifetime PRO (`RM9.90`): Ad-free + unlimited PDF exports + unlimited side-by-side comparisons.
