# SofaBaton App — account-free & privacy-patched

## Motivation

I bought myself a Sofabaton X2 and much to my dismay these bastards require a fucking app and an account to use a fucking goddamned remote control.
In an age of Smart TV's spying on us no less!  

I was able to setup my hub, the remote and the app without user registration or any telemetry. 

I made this for myself, maybe someone else would benefit.

This repo takes the original SofaBaton Android app (`www.romateck.com.u1` 4.1.6), removes
unsolicited account registration, telemetry and background cloud communication.

Backups are exported and made locally.

Preferences for the app modifications are found under:
Me > Settings > Privacy Preferences

For local X2 RF diagnostics and manual A-OK AC123 waveform tests, see
[the standalone x2rf CLI](tools/x2rf/README.md). It does not require an APK
build, Home Assistant, or a successful learn to test a specification.

## Prerequisites

- [Nix with flakes enabled](https://nix.dev/install-nix.html)
- [Download the original SofaBaton 4.1.6 (167) APK from APKPure](https://apkpure.net/sofabaton-smart-remote/www.romateck.com.u1/download/4.1.6).
  Save it as `SofaBaton.apk` in the repository root. Git ignores this file.
  - SHA-256: `c4db3231ce855fd86a1d77f8249720574de1ae5837e9c66155c1203a0601ca9c`

## Build from a clean clone

From the repository root, supply the **original** 4.1.6 (167) APK, not an
APK signed by this project. No `decoded/`, `jadx/`, Android SDK installation
or previous build output is required.

```bash
cp /path/to/original/SofaBaton.apk ./SofaBaton.apk
nix develop -c make verify
```

This creates `out/SofaBaton-unsigned.apk` and `out/SofaBaton-signed.apk`
(package `www.romateck.com.u1`). The build checks the input SHA-256 before
decoding, creates a fresh apktool project and framework directory under `out/`,
applies the numbered patches in order without fuzz, checks the resulting hooks,
then rebuilds, signs and verifies the APK. Temporary sources are removed on exit.
An existing local `decoded/` is neither read nor modified by `make verify`.

`flake.lock` pins the toolchain; the shell also pins the Android 8.0 compile
framework and D8 by hash. The first run needs access to the Nix inputs and
compiler downloads. Java sources in
`android-addon/src/` compile separately from the decoded app. Only that code is
placed in `classes5.dex`; the stock hub bridge lives in `classes4.dex`.
Verification checks ZIP integrity, signature, DEX layout and class uniqueness,
native alignment, original public resource IDs and the non-exported activities.

Install:
```bash
nix develop -c adb install out/SofaBaton-signed.apk
```

This won't update over the Play Store version (different signature).
Uninstall the original first if you have it.

**Keep a private backup of `out/test.keystore`** if you want to update an
existing installation. Restore it to the same path before building on a new
machine. A missing keystore generates a new identity, so signed APKs from
independent fresh clones will differ. Never commit the key. The default
password (`sofabaton-test`) is public; this is a development key only.

## Privacy Preferences

Open **Privacy Preferences** on the product chooser before connecting, or from
X2 settings. Changes are local to this installation. Reset restores these
defaults without changing hub contents, files or other app settings.

- IR and Bluetooth databases: independently **on**. Turn IR off to use the
  generic offline learning path without a brand or category lookup.
- App and firmware checks: independently **Manual** or **Off**, initially
  Manual. The app check shows upstream release notes only. Firmware release
  searches require a tap, and installation remains a separate decision.
- Hue online discovery, Govee setup and LIFX setup: **off**. Local discovery
  and existing commands are separate. Disabling setup does not revoke access
  or stop the hub from executing previously saved cloud commands.
- Local backup: **on**, manual only. Turning it off does not delete files.
- Support/chat, surveys, reporting, telemetry, push and automatic update
  polling are permanently disabled. These controls are not a network firewall.

## Encrypted local backup and restore

Connect to the X2 (hardware version 3) and open **Local backup & restore**.
Choose **Export encrypted backup**, a local destination and a strong passphrase.
The file picker requests local providers, but providers control where data is
stored. Use a folder on the device. The app reopens and decrypts each completed
file to verify it. Passphrases are not stored or recoverable.

The `.x2backup` v1 format has a 37-byte authenticated header: `X2AR`, version
byte 1, big-endian four-byte plaintext length, random 16-byte salt and random
12-byte nonce. PBKDF2-HMAC-SHA256 (600,000 iterations) derives the AES-256-GCM
key; a 16-byte tag follows the ciphertext. Canonical UTF-8 JSON is limited to
16 MiB. Only authenticated, schema-validated snapshots are used. There is no
plaintext temporary file, share key, server upload or cloud fallback.

Coverage: IR, Bluetooth and RF device records, activities, learned keys, power
mode, button order, input sources, short/long mappings and macros. Imports
preserve local slots and display order on matches, and append new records in
source order. The archive includes firmware metadata and a hash of the hub ID,
not app preferences, account data or Bluetooth pairing material. Re-pair
Bluetooth if necessary. Wi-Fi/vendor commands and unknown key types are
excluded as whole records, with type and slot retained to flag dependencies.
The stock reader has no retry-settings operation: v1 explicitly marks retries
unavailable. This is not a complete hub image.

1. Open the backup and enter its passphrase. **Preview** reads the current
   hub without writing. Review additions, in-place edits, skips and exclusions.
2. Resolve duplicates or reused slots by matching a target, keeping its
   settings, creating a separate record or skipping. Missing dependencies,
   unresolvable buttons and capacity conflicts block Apply. Existing items
   support name, icon, visibility, IR channel and device power mode changes.
   Different key payloads, macros, mappings, inputs or other unproven in-place
   changes require keeping the target, separating the item or skipping it.
   Nothing is deleted to make room. Target-only keys and records are retained.
3. Choose a **different** safety file and confirm the operation and passphrase.
   The app verifies an encrypted copy of the previewed target and re-reads the
   hub before the first write. It waits for acknowledgements, reads back the
   result, and requests synchronization only after verification.
4. If interrupted, stop other hub activity and reconnect. A final unacknowledged
   change may already have landed. Open the original or safety file for a **new
   preview** and verify the hub before proceeding. No automatic retry, rollback,
   deletion or factory reset occurs. A safety file cannot undo additions.

Host tests use synthetic configurations and a simulated hub. Before relying on
restore, test an export and preview first, then use an explicitly approved
disposable X2 configuration for additions and edits. Verify unrelated records,
retained IDs and a repeat preview with zero writes. Hardware behavior, actual
network request counts and Android lifecycle/UI still require device testing.

## Patch-based rebuild

Git stores the build scripts, locked environment, numbered patches and Java
add-on, not the APK or decompiled source trees. The build applies the patches
automatically. The historical aggregate is not part of the series.
Patch 17 captures pre-existing differences in `jm0`, `ChooseProductActivity`,
`UMainActivity` and `ScanActivity`. Patches 18–23 cover preferences and shared
entry points, permanent removals, manual updates, catalogues, lighting and the
local backup bridge. The Java sources are built directly, not patched into JADX.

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

### Non-destructive verification

```bash
nix develop -c make replay     # fresh replay and hook checks; compare local decoded/ if present
nix develop -c make test       # fresh replay, static checks and host-side Java tests
nix develop -c make reproduce  # two clean unsigned builds; require identical SHA-256
```

`make reproduce` checks unsigned bytes on the current platform with the locked
toolchain. ZIP entry order and timestamps are normalized. It does not generate
or replace a signing key. Use `make verify` separately for signature checks.

For local development, `nix develop -c make decode` creates a patched, ignored
`decoded/` for inspection. If it exists, the command compares it with a fresh
replay instead of overwriting it. To refresh a stale copy, move it aside first.
Capture smali/resource edits in the next sequential `patches/NN-description.patch`
using `a/decoded/...` and `b/decoded/...` paths. Run `make replay` to confirm
the patch reproduces your edits. The comparison ignores apktool's `build/`,
`dist/` and `original/` directories. Only changes in the patch series or
`android-addon/` affect APK builds. Porting to another APK requires updating
the pinned digest and rechecking resource IDs, method descriptors and hub encodings.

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
- IR/BT catalogues and code downloads when enabled and requested
- Manual app/firmware checks when enabled and requested
- Hue online discovery (`discovery.meethue.com`) when enabled
- Govee/LIFX cloud APIs (if explicitly used)
- MQTT to your broker (local)
- Hub-local TCP/UDP (local)

## Architecture notes

- `decoded/` is an optional local apktool project (smali + resources)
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
make decompile   # Generate optional patched project and Java reference
make java        # Regenerate Java reference only
make decode      # Create or compare local patched decoded/ (alias: make patch)
make build       # Build unsigned APK from the original APK and patches
make sign        # Build + sign with test key
make verify      # Sign + verify signature and package identity
```
