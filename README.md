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

| Commit | Content |
|--------|---------|
| `baseline` | Pristine decode of the original APK (30,107 files) |
| `privacy` | 11 files, 28 insertions, 154 deletions |
| `docs` | README update |
| `build` | Patch files + Makefile patch/repatch targets |
| `auth` | Fabricated local session (login bypass) + patch 09 |

To review the source changes against the pristine decode:
```bash
git diff bb8ec98c --stat
git diff bb8ec98c
```

## Patch-based rebuild

The `patches/` directory contains re-appliable patch files. Each patch targets
a specific privacy concern and can be applied independently.

| Patch | Lines | Removes |
|-------|-------|---------|
| `01-remove-firebase-manifest.patch` | 47 | FirebaseInitProvider, messaging services, analytics |
| `02-remove-hyphenate-init.patch` | 71 | Hyphenate EMClient.init() with FCM config |
| `03-remove-activation-report-fcm-token.patch` | 86 | Hub activation report + FCM token upload |
| `04-remove-auto-app-update-check.patch` | 21 | APPUPDATELOG on startup |
| `05-remove-auto-firmware-check-chain.patch` | 32 | CheckUpgradeX2Utils/XUtils chains |
| `06-remove-systemmessage.patch` | 21 | SYSTEMMESSAGE |
| `07-remove-survey-check.patch` | 13 | ISSURVEY |
| `08-remove-addlog-device-reports.patch` | 76 | ADDLOG in Sonos/Hue/Roku/RF |
| `09-fabricate-local-session.patch` | 40 | Seeds a local identity to skip the login gate |
| `10-reduce-http-logging-to-none.patch` | 28 | HttpLoggingInterceptor BODY→NONE in SofabatonApp + l5 |
| `11-remove-old-mainactivity-telemetry.patch` | 30 | GETUNREADNUM + FirebaseMessaging in u/ui MainActivity |
| `12-remove-report-channel.patch` | 13 | REPORTCHANNEL voluntary upload |
| `13-remove-cloud-api-state-call.patch` | 13 | SETAPISTATE (sends email + refresh token) |
| `14-remove-learn-third-step-addlog.patch` | 13 | ADDLOG in U-series learn flow |
| `15-offline-hub-setup-token-refresh.patch` | 180 | Continues hub setup offline when token refresh fails |
| `16-friendly-cloud-skip-strings.patch` | 119 | Rewords cloud-binding failure as expected, OK to continue |
| `all-privacy-changes.patch` | 367 | Combined (01–08 only) |

### Re-apply to a new APK version

```bash
# Replace SofaBaton.apk with the new version
make clean-patches    # removes decoded/
make repatch          # fresh decode + apply all patches
make verify           # build + sign + verify
```

### Apply to current tree (already-patched is fine)

```bash
make patch            # applies any missing patches (skips already-applied)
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
- Device-add usage reports (`ADDLOG` in Sonos/Hue/Roku/RF + U-series learn flow)
- Unread message count (`GETUNREADNUM` in X, U and legacy activities)
- Survey check (`ISSURVEY`)
- System messages (`SYSTEMMESSAGE`)
- Report channel upload (`REPORTCHANNEL`)
- Cloud API state toggle (`SETAPISTATE` — sent email + refresh token)

### HTTP logging
- `HttpLoggingInterceptor` reduced from `BODY` to `NONE` in both OkGo clients
  (previously dumped all HTTP request/response bodies — including auth tokens,
  emails, device configurations, IR codes — to logcat)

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

## Account-free operation

The login gate is a single SharedPreferences string: `WelcomeActivity` routes
to `EspLoginActivity` when `esp_email` is empty. Patch 09 seeds a local
identity (`owner@x2.local` / `x2-local-owner`) when none exists, so the app
starts without a SofaBaton account. A real login still works and overwrites
the seeded identity; the seed only applies when prefs are empty.

Hub provisioning also completes without an account. Earlier in onboarding,
`SetupHubTwoActivity` (and `NetTipActivity` for re-setup) attempt a silent
token refresh (`POST /dev/v1/login` with the stored refresh token) before the
BLE/WiFi steps. Stock behavior on failure: wipe the session and force
re-login. Patch 15 changes the error handler (`o0OO0O0.error`, cases 3 and 5)
to keep the session and continue offline to `NetHubActivity` — exactly what
the success path does. With a real account the refresh still runs and fresh
tokens are used.

`ProvisionActivity` then sends `cloud_user_assoc` with an empty userID,
delivers WiFi credentials, and only then attempts the cloud user-mapping
(`PUT /dev/v1/user/nodes/mapping`), which fails without a valid token. Every
error path still enables the OK button, and the button only requires the local
provisioning flag (`OooOo0`, set by `deviceProvisioningSuccess()` before and
independently of the cloud steps), so the flow continues to local hub
discovery. Steps 4–5 simply show a red error.

Not available without an account (enforced server-side, cannot be patched
client-side): hub↔account cloud association, remote access outside the LAN,
voice-assistant linking, and cloud backup/restore.

## Commands

```bash
make decompile   # Decode APK + generate Java reference
make java        # Regenerate Java reference only
make patch       # Apply patches to current decoded/ tree
make repatch     # Fresh decode + apply all patches
make clean-patches # Remove decoded/ (for re-decode from new APK)
make build       # Rebuild unsigned APK from decoded/
make sign        # Build + sign with test key
make verify      # Sign + verify signature and package identity
```
