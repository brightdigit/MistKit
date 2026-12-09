# [MK-301] Create Android standalone `.aar` and offline `m2repo.zip` packaging & runtime verification scripts

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-301` |
| **Phase** | Phase 3A — Standalone Downloadable Artifacts & Local Drop-In Use |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-104`](MK-104-android-api-floor-and-live-e2e-ci.md), [`MK-202`](MK-202-mistkit-android-kotlin-library.md) |
| **Unblocks** | [`MK-303`](MK-303-native-artifacts-ci-and-release.md), [`MK-401`](MK-401-example-mistdemo-android.md) |
| **Labels** | `platform:android`, `packaging`, `ci` |

---

## Context & Motivation

> **Design Principle (Phase 3A):** Requires **zero external registry accounts, API tokens, or GPG/Authenticode keys**. Every PR and tagged GitHub Release produces ready-to-use files that developers can download and drop straight into Android Studio.

Dropping a bare `.aar` into `app/libs/` works for quick testing, but Gradle ignores transitive POM dependencies on flat `.aar` files. Producing **both** `mistkit-android-<ver>.aar` and `mistkit-android-m2repo-<ver>.zip` (a zip of a local Maven repository folder) gives local/offline Android developers full transitive dependency resolution (`okhttp`, `kotlinx-serialization`, `datastore`) with a single `maven { url = uri("./local-m2") }` line, while guaranteeing 16 KB ELF page alignment (required for Android 15+ / Google Play) and complete Swift `.so` runtime bundling.

## Affected Files

- `Scripts/package-android-artifacts.sh` *(new)*
- `Scripts/bundle-android-runtime.py` *(new)*
- `android/mistkit-android/build.gradle.kts` (`maven-publish` local folder repository target)

## Implementation Tasks

1. Write `Scripts/package-android-artifacts.sh`:
   - Cross-compile `MistKitFFI` (`-c release`) for `aarch64-unknown-linux-android33` (or `android28` per [`MK-104`](MK-104-android-api-floor-and-live-e2e-ci.md)) → `arm64-v8a` and `x86_64-unknown-linux-android33` → `x86_64`, passing `-Xlinker -z -Xlinker max-page-size=16384 -Xlinker --gc-sections -Xlinker --version-script=Sources/MistKitFFI/exports.map`.
2. Write `Scripts/bundle-android-runtime.py`:
   - Inspect `libMistKitFFI.so` recursively with `llvm-readelf -d` (`NEEDED` tags).
   - Copy every required Swift Android SDK `.so` (`libswiftCore.so`, `libswift_Concurrency.so`, `libFoundation.so`, `libFoundationEssentials.so`, `libFoundationInternationalization.so`, `libdispatch.so`, `libBlocksRuntime.so`, etc.) and NDK `libc++_shared.so` into `jniLibs/<abi>/`.
   - Assert **zero** unresolved non-system `.so` dependencies and verify 16 KB (`0x4000`) `LOAD` segment alignment via `llvm-readelf -l` on all bundled `.so` files.
3. Run `./gradlew :mistkit-android:assembleRelease :mistkit-android:publishReleasePublicationToLocalFolderRepository` and output:
   - `dist/mistkit-android-<ver>.aar`
   - `dist/mistkit-android-m2repo-<ver>.zip`

## Acceptance Criteria

- [ ] `bundle-android-runtime.py` exits non-zero if any transitive Swift `.so` is missing or if any `.so` violates 16 KB page alignment.
- [ ] Both `dist/mistkit-android-<ver>.aar` and `dist/mistkit-android-m2repo-<ver>.zip` are generated reproducibly on `ubuntu-24.04`.

## Related Issues & References

- Blocked by: [`MK-104`](MK-104-android-api-floor-and-live-e2e-ci.md), [`MK-202`](MK-202-mistkit-android-kotlin-library.md)
- Unblocks: [`MK-303`](MK-303-native-artifacts-ci-and-release.md), [`MK-401`](MK-401-example-mistdemo-android.md)
- Roadmap index: [`../README.md`](../README.md)
