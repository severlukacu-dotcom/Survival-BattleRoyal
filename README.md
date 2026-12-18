# SURVIVAL BATTLE ROYALE VIP — Phase 1.0

Game sinh tồn offline cho iPhone, xây dựng bằng SwiftUI + SceneKit, deployment target iOS 15.0.

## Repository layout

- `SurvivalBattleRoyale/SurvivalBattleRoyale.xcodeproj`: Xcode project
- `SurvivalBattleRoyale/SurvivalBattleRoyale/App`: SwiftUI app and menu
- `SurvivalBattleRoyale/SurvivalBattleRoyale/Game`: SceneKit game screen, world and offline bot controller
- `SurvivalBattleRoyale/SurvivalBattleRoyale/Info.plist`: app metadata
- `.github/workflows/build-ipa.yml`: GitHub Actions build pipeline

## Phase 1 gameplay

- Procedural 3D training island, TPS camera and touch joystick
- Player movement, look, jump, fire, reload and pickups
- Offline AI bots, health, ammunition, shrinking safe zone
- Victory/defeat overlay and persistent match statistics

This is an early playable prototype, not a PUBG/Free Fire feature-equivalent release. Parachuting, advanced weapon classes, detailed character animation, minimap, prone/crouch, multiplayer and production-grade combat AI remain future work.

## Build IPA with GitHub Actions

1. Open the repository's **Actions** tab.
2. Select **Build Survival Battle Royale VIP IPA**.
3. Select **Run workflow** on branch `main`.
4. Download the `Survival-BattleRoyale-VIP-IPA` artifact when the run succeeds.
5. If build fails, download `Survival-BattleRoyale-Build-Logs`.

The workflow builds Release for generic iOS device and packages `Survival-BattleRoyale-VIP.ipa`. It also checks the archive contents before uploading.

## Signing

Without signing secrets, the workflow creates an **unsigned IPA** using `CODE_SIGNING_ALLOWED=NO`. An unsigned IPA cannot be installed directly on a normal iPhone. Re-sign it with a valid certificate and matching provisioning profile.

For Ad Hoc signing, add these repository Actions secrets:

- `IOS_P12_BASE64`: Base64-encoded P12 certificate
- `IOS_P12_PASSWORD`: P12 export password
- `IOS_PROFILE_BASE64`: Base64-encoded provisioning profile
- `IOS_TEAM_ID`: Apple Developer Team ID

The profile must match the app bundle identifier `com.quocchien.survivalbattleroyale`, the certificate and the target devices. Keep all private keys and passwords in GitHub Secrets only.

## Local project

Open `SurvivalBattleRoyale/SurvivalBattleRoyale.xcodeproj` in Xcode, choose the `SurvivalBattleRoyale` scheme and build for an iOS 15+ device or simulator.
