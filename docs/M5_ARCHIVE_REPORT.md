# Waystone: A Bridge Puzzle — M5 Archive Report (Xcode 27 / signed IPA)

## Status

M5 ASC preparation is **complete; only App Review submission remains on hold** until the existing App Review queue clears. Build 1 was compiled and signed on the `xcode-27` GitHub runner with **Xcode 27 / iOS 27.3 SDK**, then uploaded to App Store Connect and processed as `VALID`.

- Workflow: `lm203688/followdeck-ios/.github/workflows/waystone-ios-archive.yml`
- Archive run: `50937618214` (`upload=false`, conclusion `success`)
- Upload run: `50948019672` (`upload=true`, input `build=1`, conclusion `success`; step 11 `Upload to App Store Connect` succeeded)
- Artifact: `Waystone-ipa` (artifact ID `17497616471`)
- Saved IPA: `dist/Waystone-1.0-build1.ipa`
- IPA size: `58,782,456` bytes
- SHA-256: `37BC00842CE01A4E87E4D6EFE583A12B582907AFA4A1AE261E62A97CF9B3BB08`

## Verified IPA contents

| Field | Value |
|---|---|
| Bundle identifier | `com.lixing.waystone` |
| Display name | `Waystone: A Bridge Puzzle` |
| Version / build | `1.0` / `1` |
| Minimum iOS | `16.0` |
| Device families | iPhone + iPad (`UIDeviceFamily = [1, 2]`) |
| Orientation | Portrait only |
| Architecture | `arm64` |
| SDK | `iphoneos27.3` (`DTSDKName`), `DTSDKBuild = 24C60` |
| Xcode | `2730` (`27C47`) |
| Encryption flag | `ITSAppUsesNonExemptEncryption = false` |
| Signing | Apple Distribution, manual signing, Team `98KA35Y747` |
| Provisioning profile | `Waystone Godot App Store 1797900937` (`bf366773-18b7-4356-92c5-9da3c7469c5b`), expires 2027-12-14 |
| Entitlements | `98KA35Y747.com.lixing.waystone`; `get-task-allow = false`; `beta-reports-active = true` |

The signed bundle ships `Assets.car`, `AppIcon60x60@2x.png`, `AppIcon76x76@2x~ipad.png`, `PrivacyInfo.xcprivacy` and the Godot pack `ios.pck`.

## App Store Connect state

- App record: Apple ID `6850462952`, bundle `com.lixing.waystone`, SKU `WAYSTONE001`, name `Waystone: A Bridge Puzzle`, primary locale `en-US`.
- Version 1.0: `6a0a1271-940d-40b2-a731-b547b05d15c3`, state `PREPARE_FOR_SUBMISSION`.
- Metadata: promotional text, description, keywords, subtitle, support/marketing/privacy URLs and copyright written and read back; content-rights declaration set to `DOES_NOT_USE_THIRD_PARTY_CONTENT`.
- Categories: Games → Puzzle (primary), Games → Casual (secondary).
- Age rating: 4+ (all content declarations NONE/false).
- Price: US$4.99 (manual schedule, no IAP).
- Screenshots: eight `APP_IPHONE_67` (1320×2868) and eight `APP_IPAD_PRO_3GEN_129` (2064×2752); 16/16 assets `COMPLETE`.
- App Privacy: published as "Data Not Collected".
- Availability: 174 countries/regions on, mainland China off (web UI shows "供应情况（174 个国家或地区）" and "中国大陆 状态 未供应").
- Build: build `1`, ID `c8bc3205-7939-4d6e-b1fc-e32cdb331eef`, `processingState = VALID`, attached to version 1.0.
- App Review detail: `98df8ced-01ae-4ab0-826b-c4f12196c2ec` created with English review notes and review contact; demo account not required.
- Existing App Review queue checked on 2026-12-22: previously submitted games remain `WAITING_FOR_REVIEW`, so no App Review submission has been created for Waystone.

## Still pending for M5

1. Submit version 1.0 for App Review once the existing review queue clears (using the `reviewSubmissions` flow).
2. After approval and release, export a full local backup to `C:\Users\xing\Desktop\应用\游戏\iOS游戏备份\` and update `备份清单.md` / `备份校验.json`.