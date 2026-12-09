# [MK-104] Validate Android NDK minimum API floor (API 28 vs API 33) and live Windows/Android E2E CI

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-104` |
| **Phase** | Phase 1 — SwiftPM Runtime Parity, Core Fixes & Live CI Verification |
| **GitHub Action** | Update existing issues `#456` (Android) and `#457` (Windows) |
| **Blocked By** | [`MK-103`](MK-103-asset-transport-and-android-ca.md) |
| **Unblocks** | [`MK-301`](MK-301-android-aar-m2repo-packaging.md) |
| **Labels** | `platform:android`, `platform:windows`, `ci` |

---

## Context & Motivation

`MistKit` currently builds and tests Android API levels `33` and `34` in `.github/workflows/MistKit.yml`, and live CloudKit E2E tests (`MistDemo-Integration.yml`) only execute on Linux/macOS. Lowering the validated Android NDK floor to **API 28 (Android 9)** (the floor of the official Swift 6.3 Android SDK) expands commercial Android device coverage from ~75% to >95%, while running live `mistdemo` public smoke tests on Windows and Android closes `#456` and `#457`.

> **Runner Note:** Per `.github/workflows/MistKit.yml`, Swift builds on Windows currently require `windows-2022` because `windows-2025`'s MSVC STL 14.52 breaks `swift-crypto` (`STL1000`, requires Clang 22). Use `windows-2022` for Swift compilation until a Clang-22-compatible Swift toolchain ships.

## Affected Files

- `.github/workflows/MistKit.yml`
- `.github/workflows/MistDemo-Integration.yml`
- `README.md` / DocC platform support tables (`Sources/MistKit/Documentation.docc/`)

## Implementation Tasks

1. Add Android API 28 (`aarch64-unknown-linux-android28` / `x86_64-unknown-linux-android28`) to the Swift 6.3 Android build check in `.github/workflows/MistKit.yml` (retaining API `33`/`34` emulator runs) and document the exact minimum supported API level.
2. Add a Windows job (`windows-2022`) to `.github/workflows/MistDemo-Integration.yml` running `swift run mistdemo test-public` (verifying Windows Schannel TLS, `ServerToServerAuthManager` ECDSA P-256 signing, and CDN asset upload).
3. Add an `android-emulator-integration` job to `.github/workflows/MistDemo-Integration.yml` (`workflow_dispatch` + scheduled/release gate) that pushes a cross-compiled `mistdemo` binary to an API 34 emulator via `adb push`, initializes `AndroidCABootstrap`, and executes `mistdemo test-public`.

## Acceptance Criteria

- [ ] Live HTTPS requests against `api.apple-cloudkit.com` succeed on both Windows (`windows-2022`) and the Android emulator in `.github/workflows/MistDemo-Integration.yml`.
- [ ] Minimum supported Android API level (API 28 or documented toolchain floor) is enforced in CI and reflected in `README.md` / DocC.
- [ ] `#456` and `#457` are ready to close upon green live integration runs.

## Related Issues & References

- Existing issues: `#456` (*Verify Android Support*), `#457` (*Verify Windows Support*)
- Memory: [`.agents/memory/reference_android_emulator_flake.md`](../../../memory/reference_android_emulator_flake.md)
- Roadmap index: [`../README.md`](../README.md)
