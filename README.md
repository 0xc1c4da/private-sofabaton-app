# SofaBaton X2 — account-free, privacy-patched build

## What this repo does

Takes the original SofaBaton Android app (`www.romateck.com.u1` 4.1.6), removes
unsolicited telemetry and background cloud communication, and produces a
signed APK you can install and test.

## Prerequisites

- Nix with flakes enabled
- The original `SofaBaton.apk` (not tracked in git, provide it locally)
  - SHA-256: `c4db3231ce855fd86a1d77f8249720574de1ae5837e9c66155c1203a0601ca9c`

## Build

```bash
nix develop -c make verify
```

Produces `out/SofaBaton-signed.apk` (package `www.romateck.com.u1`).

Install:
```bash
adb install out/SofaBaton-signed.apk
```

This won't update over the Play Store version (different signature).
Uninstall the original first if you have it.

The test keystore is generated automatically at `out/test.keystore`
(password `sofabaton-test`). Replace with your own for production.

## Git structure

Two commits capture the full delta from the original:

| Commit | Content |
|--------|---------|
| `baseline` | Pristine decode of the original APK (30,107 files) |
| `privacy` | 11 files, 28 insertions, 154 deletions |

To review the patches:
```bash
git diff HEAD~1 --stat
git diff HEAD~1
```

## What was removed

### Firebase and push
- `FirebaseInitProvider`, `FirebaseMessagingService`, `ComponentDiscoveryService`
- `FirebaseInstanceIdReceiver`, all Google `AppMeasurement` services
- `FirebaseMessaging.getToken()` calls in main activities

### Hyphenate chat SDK
- `EMClient.init()` with FCM push configuration in `SofabatonApp`

### Telemetry and reporting
- Hub activation report (`LOGIN` URL — sent hub MAC, firmware, account, production batch)
- Device-add usage reports (`ADDLOG` in Sonos/Hue/Roku/RF activities)
- Unread message count (`GETUNREADNUM`)
- Survey check (`ISSURVEY`)
- System messages (`SYSTEMMESSAGE`)

### Automatic update checks
- `APPUPDATELOG` on startup (manual check in X2 settings preserved)
- `CheckUpgradeX2Utils`/`CheckUpgradeXUtils` firmware check chains after hub connect
  (replaced with direct listener call to preserve connection flow)

## What still makes network requests

- Login/registration (if used)
- IR/BT catalogues and code downloads (`api.furrykid.com`)
- Cloud backup/restore
- Hue discovery (`discovery.meethue.com`)
- Govee/LIFX cloud APIs (if explicitly used)
- MQTT to your broker (local)
- Hub-local TCP/UDP (local)

## Architecture notes

- `decoded/` is the editable apktool project (smali + resources)
- `jadx/sources/` is a read-only Java reference (regenerate with `make java`)
- Local hub communication uses UDP discovery (port 8102) and TCP (hub connects
  back to the app's server). This is unaffected by the patches.
- IR learning, device control, activities, macros and remote sync are all
  local hub operations and remain functional.
- The app requires a SofaBaton account for initial hub provisioning.
  No supported account-free onboarding procedure was identified.

## Commands

```bash
make decompile   # Decode APK + generate Java reference
make java        # Regenerate Java reference only
make build       # Rebuild unsigned APK from decoded/
make sign        # Build + sign with test key
make verify      # Sign + verify signature and package identity
```
