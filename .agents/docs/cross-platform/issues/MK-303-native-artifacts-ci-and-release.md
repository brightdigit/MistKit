# [MK-303] Add `native-artifacts.yml` PR smoke-test workflow & automated GitHub Release asset uploader

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-303` |
| **Phase** | Phase 3A — Standalone Downloadable Artifacts & Local Drop-In Use |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-301`](MK-301-android-aar-m2repo-packaging.md), [`MK-302`](MK-302-windows-nupkg-cpp-sdk-packaging.md) |
| **Unblocks** | [`MK-304`](MK-304-publish-maven-central.md), [`MK-305`](MK-305-publish-nuget-and-github-packages.md), [`MK-306`](MK-306-vcpkg-port-and-automation.md), [`MK-403`](MK-403-multiplatform-developer-docs.md) |
| **Labels** | `ci`, `release`, `packaging` |

---

## Context & Motivation

Developers and reviewers need downloadable artifacts on pull requests and official GitHub Releases, verified in clean "zero-Swift-installed" consumer environments before any file is published.

> **Runner Note:** Keep the Swift-building Windows job on `windows-2022` while `windows-2025`'s MSVC STL 14.52 blocks `swift-crypto` (see `.github/workflows/MistKit.yml`). The zero-Swift consumer smoke test (`dotnet` + CMake C++20) can run on `windows-2025`.
>
> **Release Tag Note:** Per `AGENTS.md` § Release Process, MistKit release tags are unprefixed (`1.0.0`, `1.0.0-beta.7`), while release branches are `v`-prefixed (`v1.0.0-beta.7`). Trigger release-asset upload on semver tags matching MistKit's existing `release.yml` convention rather than `v*` alone.

## Affected Files

- `.github/workflows/native-artifacts.yml` *(new)*
- `.github/workflows/release.yml`

## Implementation Tasks

1. Create `.github/workflows/native-artifacts.yml` triggered on `pull_request` (path-filtered to `Sources/**`, `Package.swift`, `android/**`, `dotnet/**`, `Scripts/**`), `workflow_dispatch`, and release tag pushes (matching `release.yml`):
   - **`android-artifacts` (`ubuntu-24.04`):** Runs `Scripts/package-android-artifacts.sh`, unzips `mistkit-android-m2repo-<ver>.zip` into an isolated temp directory outside the repo, builds a clean Android consumer test APK against that offline repo, runs an emulator smoke test calling `CloudKitService`, and uploads `.aar` + `m2repo.zip` via `actions/upload-artifact`.
   - **`windows-artifacts` (`windows-2022` build, `windows-2025` consumer smoke):** Runs `Scripts/package-windows-artifacts.ps1`, clears Swift from `PATH` (or hands artifacts to a Swift-free `windows-2025` smoke job), runs `dotnet add package BrightDigit.MistKit --source ./dist` on a clean `net8.0` console app + CMake C++20 build against `MistKitFFI-windows-x64-<ver>.zip`, executes both binaries, and uploads `.nupkg`, `.snupkg`, and `.zip`s via `actions/upload-artifact`.
2. Add a `release-assets` job (gated on release tag refs):
   - Consolidates all Phase 3A files, generates `SHA256SUMS.txt`, creates SLSA build provenance attestations (`actions/attest-build-provenance`), and uploads all files to the GitHub Release (`gh release upload "${GITHUB_REF_NAME}" dist/* --clobber`).

## Acceptance Criteria

- [ ] Every qualifying PR produces downloadable `mistkit-android` (`.aar` + `m2repo.zip`) and `BrightDigit.MistKit` (`.nupkg` + Windows C/C++ `.zip`s) workflow artifacts.
- [ ] Smoke tests execute cleanly with the Swift toolchain completely absent from `PATH`.
- [ ] Tagging a release automatically attaches all 6 binary archives + `SHA256SUMS.txt` + build provenance to the GitHub Release without requiring external registry secrets.

## Related Issues & References

- Blocked by: [`MK-301`](MK-301-android-aar-m2repo-packaging.md), [`MK-302`](MK-302-windows-nupkg-cpp-sdk-packaging.md)
- Unblocks: [`MK-304`](MK-304-publish-maven-central.md), [`MK-305`](MK-305-publish-nuget-and-github-packages.md), [`MK-306`](MK-306-vcpkg-port-and-automation.md), [`MK-403`](MK-403-multiplatform-developer-docs.md)
- Memory: [`.agents/memory/project_release_process.md`](../../../memory/project_release_process.md)
- Roadmap index: [`../README.md`](../README.md)
