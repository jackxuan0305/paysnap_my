# PaySnap MY — Google Play 上线检查清单（零后端版）

> 包名：`com.jxdigital.paysnap`（版本 `1.0.0+1`）  
> 架构：纯本地离线运算（零自建服务器、免登录）。

---

## 1. Git 与敏感信息防泄露
确认根目录 `.gitignore` 已忽略：
- `**/key.properties`、`*.jks`、`*.keystore`
- `flutter_paysnap/build/`、`build/symbols/`

## 2. 替换测试 ID 与正式签名
1. 配置正式上传签名文件 `flutter_paysnap/android/key.properties`（[build.gradle.kts](file:///C:/work/vue/paysnap_my/flutter_paysnap/android/app/build.gradle.kts) 已配置缺少 `key.properties` 时拒绝构建 `.aab`）。
2. 在 **Google AdMob** 创建 PaySnap MY 应用与广告单元：
   - 替换 `flutter_paysnap/android/app/src/main/AndroidManifest.xml` 中的测试 App ID（`ca-app-pub-3940256099942544~3347511713`）。
   - iOS 同步替换 `flutter_paysnap/ios/Runner/Info.plist` 中的 `GADApplicationIdentifier`。
3. 在 **RevenueCat** 创建项目与 `pro` entitlement（Lifetime RM 9.90 一次性买断）。

## 3. 静态法律页托管（`docs/site/`）
将 `docs/site/` 部署到 GitHub Pages / Cloudflare Pages（免费 HTTPS）：
- `index.html`（落地页 & `app-ads.txt` 域名）
- `privacy/index.html`（填入 Play Console 隐私政策 URL）
- `terms/index.html`
- 如接 AdMob，记得在站点根目录补上 `app-ads.txt`。

## 4. 商店素材（`docs/store_assets/`）
- **App Icon**：已生成 `paysnap_icon_512.png`（Play Store）与 `paysnap_icon_1024.png`（App Store），并已同步覆盖 Android 全套 `mipmap-*` 和 iOS `AppIcon.appiconset`。
- **Feature Graphic (1024×500)**：将 Stitch 宣传图里两部手机内的画面替换为**真机实截界面**（避免 AI 小字乱码），并将左侧图标统一为 `paysnap_icon_512.png`。
- **Play Console 文案**：直接使用 [LAUNCH_COPY_MY.md](file:///C:/work/vue/paysnap_my/docs/LAUNCH_COPY_MY.md)。

## 5. Play Console Data Safety
- **Contains Ads**：`Yes`（免费版含 Banner 与可选激励视频；PRO 永久去广告）。
- **Financial info / Salary inputs**：注明所有数据仅在本地设备计算与存储，**不上传至开发者服务器**。
- **Device or other IDs**：仅用于 AdMob 广告与 RevenueCat 内购校验。
- **免责声明**：商店文案与 PDF 页脚已注明非 KWSP / PERKESO / LHDN / 银行官方工具。

## 6. 打包 Release AAB
```powershell
cd flutter_paysnap
.\build_release.ps1 `
  -RevenueCatGoogleKey "<REVENUECAT_PUBLIC_GOOGLE_KEY>" `
  -AdmobBannerUnitId "<ADMOB_BANNER_UNIT_ID>" `
  -AdmobRewardedUnitId "<ADMOB_REWARDED_UNIT_ID>"
```
> 可先加 `-DryRun` 做参数预检。正式发包后建议安装 Release 包在真机上核验 R8 混淆后的 PDF 导出、广告与内购流程。
