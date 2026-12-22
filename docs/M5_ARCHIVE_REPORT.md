# Waystone: A Bridge Puzzle — M5 Archive Report (Xcode 27 / signed IPA)

## Status

M5 preparation archive is **complete**. Build 1 was compiled and signed on the `xcode-27` GitHub runner with **Xcode 27 / iOS 27.3 SDK**. This run explicitly used `upload=false`, so nothing was uploaded to App Store Connect, no App record was created, and no review submission was made.

- Workflow: `lm203688/followdeck-ios/.github/workflows/waystone-ios-archive.yml`
- Successful run: `50937618214` (2026-12-22, conclusion `success`)
- Previous run: `50935445782` failed at `Export iOS Xcode project` because `project.godot` lacked `config/icon`; fixed in Waystone commit `08317dad332882c0591a1e9e282e62e6fe264ef6`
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

- `GET /v1/bundleIds?filter[identifier]=com.lixing.waystone` → registered (`FNXY4N89U8`), created by the archive workflow.
- `GET /v1/apps` → no Waystone app record yet; App record creation is web-only (`POST /v1/apps` returns 403).
- Upload to App Store Connect was skipped by design (`upload=false`), so build 1 is not yet attached to an ASC version.
- Existing App Review queue was still not clear at archive time, so no submission was attempted.

## Still pending for M5

1. Create the ASC app record in the App Store Connect web UI (name, primary language, bundle ID `com.lixing.waystone`, SKU `WAYSTONE001`).
2. Fill metadata, pricing (US$4.99), age rating, App Privacy, availability (exclude mainland China), and upload iPhone/iPad screenshots.
3. Upload `dist/Waystone-1.0-build1.ipa` to App Store Connect and attach build 1 to version 1.0.
4. Submit version 1.0 for App Review once the existing queue clears.