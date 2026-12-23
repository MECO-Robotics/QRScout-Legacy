# QRScout Legacy

QRScout Legacy is a dependency-free Objective-C/UIKit scouting app for the 2026 FIRST Robotics Competition game REBUILT, presented by Haas. It runs on 64-bit iPads including the iPad mini 2 on iOS 9.3.2 and iOS 12.5.8.

The legacy app mirrors the team's 2026 QRScout form:

- Prematch scouter initials, match/team numbers, seven starting positions, and no-show status
- AUTO fuel scored from 0–500, multi-select collection locations and other actions, A-Stop/stuck status, and climb result
- TELEOP fuel scored and fuel fed from 0–500, Bump/Trench use, defense received, and opposing-zone actions
- Endgame climb result plus mechanical issue, died, and tipped/fell-over status
- Postmatch scoring, passing, and defense ratings; scoring/passing methods; scoring locations; cards; pick-list choices; and comments
- Live UTF-8, keyboard-safe QR generation
- keyboard-safe QR output plus tab-separated payload and column-name clipboard actions for direct spreadsheet pasting
- Commit confirmation
- Reset behavior that keeps the scouter initials and advances a numeric match number

The interface uses a navy/red/white MECO Robotics visual system with the official Team 8324 badge in a logo-style header, a matching launch screen, rounded scouting cards, red accent markers, polished input fields, clearer counter controls, and the supplied app icon in `QRScoutLegacy/Assets.xcassets`.

## Compatibility choices

- Deployment target: iOS 9.0
- Architecture: arm64, used by the iPad mini 2
- UI framework: UIKit, including only APIs available in iOS 9
- Language: Objective-C with ARC, so there is no Swift runtime to bundle
- Dependencies: Apple system frameworks only; the app works offline
- App lifecycle: pre-scene `UIApplicationDelegate`, supported by iOS 9 and iOS 12

The project uses an Xcode 7-compatible project format. Xcode releases that still permit an iOS 9 deployment target can open, sign, build, and archive it normally. Current Xcode releases reject iOS targets below their supported range at the project-build layer, so this repository also includes a direct compiler build script.

## Build

On a Mac with Xcode and its command-line tools installed:

```sh
./scripts/test.sh
./scripts/build_legacy.sh
```

The second command creates:

- `build/Release-iphoneos/QRScoutLegacy.app`
- `build/QRScoutLegacy-unsigned.ipa`

To embed an optional no-cable update button and version the build:

```sh
APP_VERSION=1.1 BUILD_NUMBER=2 \
QRSCOUT_UPDATE_URL=https://your-host.example/qrscout/manifest.plist \
./scripts/build_legacy.sh
```

The script compiles for arm64 with an iOS 9.0 minimum, treats newer unguarded API use as an error, compiles the launch storyboard for the same minimum, and packages an unsigned IPA.

To make a development build instead:

```sh
CONFIGURATION=Debug ./scripts/build_legacy.sh
```

`BUILD_DIR=/absolute/path` can be used to place generated files elsewhere.

## No-cable updates

iOS does not allow an app to silently replace its own executable. This project supports the practical OTA workflow: host the IPA and an HTTPS OTA manifest, then tap **Update** inside the app. The app converts the manifest URL into an `itms-services` install request. The button is included only when `QRSCOUT_UPDATE_URL` is set during the build.

Create a manifest for each new build with:

```sh
./scripts/make_manifest.sh \
  https://your-host.example/qrscout/QRScoutLegacy.ipa \
  public/qrscout/manifest.plist 1.1 2
```

Upload both files to the same HTTPS host. Future releases only require uploading the new IPA and replacing the manifest; the iPad does not need to be connected to the computer. On a jailbroken iOS 12 device, AppSync/Filza can install the unsigned IPA. A normally signed OTA IPA still requires a valid Apple signing identity and provisioning profile.

## Sign and install

An unsigned IPA cannot be installed on a physical iPad. Use one of these routes:

1. Open `QRScoutLegacy.xcodeproj` in an Xcode version whose deployment range includes iOS 9.0, select your development team, change `com.qrscout.meco.legacy` if your profile requires a different bundle identifier, and run on the device.
2. Sign the generated app with a valid provisioning profile and matching Apple certificate using your organization's established signing process, then rebuild the IPA around that signed app.

For a practical period toolchain, Xcode 10.x supports an iOS 9 deployment target and iOS 12-era devices. A current Xcode toolchain can produce the unsigned binary through `scripts/build_legacy.sh`, but it cannot perform the normal project build with this deployment target.

Keep automatic date/time enabled on an older device before installing, since certificate validation is sensitive to the device clock.

## REBUILT scouting contract

REBUILT has a 20-second AUTO period followed by 2:20 of TELEOP. Starting positions, collection locations, scoring locations, and multi-select actions are written using the full names shown to the scout, such as `Outpost Trench`, `Neutral Zone`, and `Defense`. Booleans use `true`/`false`, AUTO climb results use `C`/`F`, and endgame climb levels use `L1`–`L3`.

## Spreadsheet contract

The spreadsheet payload contains exactly 29 tab-separated values in this order:

```text
Scouter Initials<TAB>Match Number<TAB>Team Number<TAB>Starting Position<TAB>No Show<TAB>Fuel Scored<TAB>Where collected Fuel<TAB>Other Auto actions<TAB>Robot Stuck or a Stop in Auto<TAB>Climbed<TAB>Fuel Scored<TAB>Bump Trench<TAB>Deffended by Opponent<TAB>Fuel Fed<TAB>Opposing Zone Actions<TAB>Climbed<TAB>Mechanical Issue<TAB>Died<TAB>Triped/Fell Over<TAB>Scoring Efectiveness<TAB>Scored How?<TAB>Scoring Location<TAB>Feeding/Passing Skill<TAB>Passed How?<TAB>Defense Skill<TAB>Yello/Red Card<TAB>First Pick<TAB>Second Pick<TAB>Comments
```

`<TAB>` above represents one literal tab character. Multi-select values use commas inside their single spreadsheet cell, for example `Outpost,Neutral Zone`. Tabs and line breaks in free text are converted to spaces so they cannot shift later values into the wrong columns. The QR image uses a compact UTF-8, Base64URL-encoded `QRSCOUT3-` record in the exact 29-field schema order. Repeated choices become small numeric codes and multi-select choices become bitmasks, keeping a typical complete entry far below the JRHC S-1103T scanner's measured 245-character limit without losing any scouting value. The record contains no Tab or Return keys, so a keyboard-wedge scanner delivers it as one complete value. QRScout refuses to display a barcode over 245 characters and asks the scout to shorten Initials or Comments instead of allowing a truncated scan. FieldScout verifies the field count and every compact value before accepting it; incomplete or out-of-range records are rejected instead of shifted into cells. **Copy Payload** still copies the tab-separated spreadsheet form. The header spellings are intentionally preserved from the supplied spreadsheet contract, including `Deffended`, `Triped`, `Efectiveness`, and `Yello`. Compact encoding, the scanner-length cap, QR image round trip, Unicode handling, and invalid-field rejection are covered by the tests.

## Verification

The repository can verify the build metadata with:

```sh
file build/Release-iphoneos/QRScoutLegacy.app/QRScoutLegacy
otool -l build/Release-iphoneos/QRScoutLegacy.app/QRScoutLegacy | grep -A4 LC_VERSION_MIN_IPHONEOS
plutil -p build/Release-iphoneos/QRScoutLegacy.app/Info.plist
unzip -t build/QRScoutLegacy-unsigned.ipa
```

Expected results include an arm64 Mach-O executable, `LC_VERSION_MIN_IPHONEOS` version `9.0`, and `MinimumOSVersion` `9.0`.

Compiler and package checks cannot replace a final launch test on the two target OS versions. Before field deployment, sign the app and smoke-test data entry, counter limits, QR scanning, clipboard actions, reset, portrait, and landscape on an iPad mini 2 running iOS 9.3.2 and another running iOS 12.5.8.

## Direct Bluetooth to FieldScout (preview)

Use an updated FieldScout laptop, open **iPad Portal → Start Bluetooth**, and enter its 10-digit code in **Set up Bluetooth** above QR Output. Choose station 1–3 for Red 1–3 or 4–6 for Blue 1–3. On Windows the lead must click Pair for each station. Confirm only expected system pairing requests. Keep QRScout open in the foreground.

Tap **Submit Match** to queue a complete entry on the iPad. Check for a saved receipt. Resetting the form does not erase pending entries. **History / QR** keeps each submitted QR code for scanning even after a restart. If the laptop reports a conflict, scan the original code for review. Confirm **Scanned manually** only after the lead verifies the row. Complete pending transfers before changing code or station. Local history stays on the device, including previous events.

Bluetooth is optional. Stop it to use only the existing QR scanner. No internet or Wi-Fi is needed for this transfer. This preview needs a real-device test with each iPad OS version before competition. Run `bash scripts/test.sh` for payload and queue checks or add `--emit-bluetooth-frame` for a sample FieldScout transfer.
