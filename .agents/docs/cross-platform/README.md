# MistKit Cross-Platform Roadmap (Android & Windows)

> **Scope:** Expand MistKit from Apple/Linux SwiftPM into full Android and Windows support across five staged phases: SwiftPM runtime & CI parity (**Phase 1**), a shared C-ABI facade with native Kotlin / C# / C++20 bindings (**Phase 2**), standalone downloadable binary artifacts with zero external registry credentials (**Phase 3A**), automated registry promotion to Maven Central / NuGet.org / `vcpkg` (**Phase 3B**), and reference apps + multi-language docs (**Phase 4**).

## Phase Summary

| Phase | Goal | Key Principle | Issues |
| :--- | :--- | :--- | :--- |
| **Phase 1** | SwiftPM runtime & live CI parity on Android and Windows | Unblock core runtime & verify real HTTPS CloudKit calls | `MK-101`–`MK-104` (`MK-102` shipped in `1.0.0-beta.6`) |
| **Phase 2** | Shared `MistKitFFI` C-ABI + native Kotlin, .NET 8, and C++20 bindings | Zero `unsafeFlags`; host OS networking (`OkHttp` / `HttpClient`) | `MK-201`–`MK-203` |
| **Phase 3A** | Standalone downloadable `.aar`, offline `m2repo.zip`, `.nupkg`, and C/C++ `.zip` | Zero external registry accounts or signing keys required | `MK-301`–`MK-303` |
| **Phase 3B** | Registry publishing (Maven Central, NuGet.org, GitHub Packages, `vcpkg`) | **Build once, promote everywhere** — never recompile Phase 3A assets | `MK-304`–`MK-306` |
| **Phase 4** | Reference apps (`MistDemoAndroid`, `MistDemoWindows`) & developer docs | End-to-end auth, asset, sync, and ADP guidance | `MK-401`–`MK-403` |

---

## Dependency & Critical-Path Graph

```mermaid
flowchart LR
    subgraph P1["Phase 1: SwiftPM Parity"]
        MK101["MK-101: Split MistKitTests (#488)"]
        MK102["MK-102: redirectURL & WebAuth (#489 - shipped)"]
        MK103["MK-103: AssetTransport & Android CA"]
        MK104["MK-104: Android API floor & E2E CI (#456/#457)"]
    end

    subgraph P2["Phase 2: C-ABI & Bindings"]
        MK201["MK-201: CMistKitFFI & MistKitFFI"]
        MK202["MK-202: mistkit-android (Kotlin/JNI)"]
        MK203["MK-203: BrightDigit.MistKit (.NET/C++)"]
    end

    subgraph P3A["Phase 3A: Standalone Artifacts"]
        MK301["MK-301: Android .aar & m2repo.zip"]
        MK302["MK-302: Windows .nupkg & C++ .zip"]
        MK303["MK-303: native-artifacts.yml & Release upload"]
    end

    subgraph P3B["Phase 3B: Registries"]
        MK304["MK-304: Maven Central"]
        MK305["MK-305: NuGet.org & GH Packages"]
        MK306["MK-306: vcpkg port & PR bot"]
    end

    subgraph P4["Phase 4: Samples & Docs"]
        MK401["MK-401: MistDemoAndroid"]
        MK402["MK-402: MistDemoWindows"]
        MK403["MK-403: Multi-platform docs (#486)"]
    end

    MK102 --> MK201
    MK103 --> MK201
    MK101 --> MK203
    MK104 --> MK301
    MK201 --> MK202
    MK201 --> MK203
    MK202 --> MK301
    MK203 --> MK302
    MK301 --> MK303
    MK302 --> MK303
    MK303 --> MK304
    MK303 --> MK305
    MK303 --> MK306
    MK301 --> MK401
    MK302 --> MK402
    MK303 --> MK403
```

---

## Master Issue Breakdown Index

Each spec under [`issues/`](issues/) is self-contained and formatted to pass directly to `gh issue create --body-file` (or `gh issue comment --body-file` for existing issues).

| ID | Phase | Spec & Proposed Title | GitHub Action | Blocked By | Labels | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :---: |
| **MK-101** | 1 | [Split `MistKitTests` to resolve Windows Swift 6.2 compiler emission abort](issues/MK-101-split-mistkit-tests-windows-swift-62.md) | Update `#488` | — | `platform:windows`, `ci`, `testing` | [ ] |
| **MK-102** | 1 | [Preserve `redirectURL` in `ErrorResponse` & `CloudKitError.authenticationRequired`](issues/MK-102-preserve-redirect-url-web-auth.md) | Verify & close `#489` *(shipped in `1.0.0-beta.6`)* | — | `library-api`, `enhancement` | [x] |
| **MK-103** | 1 | [Decouple CDN asset HTTP execution via `AssetTransport` & add Android CA store bootstrap](issues/MK-103-asset-transport-and-android-ca.md) | Create new *(coord. `#474`)* | — | `platform:android`, `library-api`, `enhancement` | [ ] |
| **MK-104** | 1 | [Validate Android NDK minimum API floor (API 28 vs API 33) and live Windows/Android E2E CI](issues/MK-104-android-api-floor-and-live-e2e-ci.md) | Update `#456` & `#457` | `MK-103` | `platform:android`, `platform:windows`, `ci` | [ ] |
| **MK-201** | 2 | [Introduce `CMistKitFFI` and `MistKitFFI` dynamic C-ABI targets without `unsafeFlags`](issues/MK-201-mistkit-ffi-c-abi-targets.md) | Create new | `MK-102`, `MK-103` | `ffi`, `architecture` | [ ] |
| **MK-202** | 2 | [Build `mistkit-android` Kotlin library (JNI bridge, Coroutines/Flow, `OkHttp`, Keystore)](issues/MK-202-mistkit-android-kotlin-library.md) | Create new | `MK-201` | `platform:android`, `ffi`, `enhancement` | [ ] |
| **MK-203** | 2 | [Build `BrightDigit.MistKit` .NET 8+ library (`LibraryImport`, NativeAOT, DPAPI/PasswordVault, C++20 header)](issues/MK-203-brightdigit-mistkit-dotnet-cpp.md) | Create new | `MK-101`, `MK-201` | `platform:windows`, `ffi`, `enhancement` | [ ] |
| **MK-301** | 3A | [Create Android standalone `.aar` and offline `m2repo.zip` packaging & runtime verification scripts](issues/MK-301-android-aar-m2repo-packaging.md) | Create new | `MK-104`, `MK-202` | `platform:android`, `packaging`, `ci` | [ ] |
| **MK-302** | 3A | [Create Windows `.nupkg` and standalone C/C++ SDK `.zip` (`win-x64`, `win-arm64`) packaging scripts](issues/MK-302-windows-nupkg-cpp-sdk-packaging.md) | Create new | `MK-203` | `platform:windows`, `packaging`, `ci` | [ ] |
| **MK-303** | 3A | [Add `native-artifacts.yml` PR smoke-test workflow & automated GitHub Release asset uploader](issues/MK-303-native-artifacts-ci-and-release.md) | Create new | `MK-301`, `MK-302` | `ci`, `release`, `packaging` | [ ] |
| **MK-304** | 3B | [Promote & GPG-sign Android artifacts to Maven Central (`com.brightdigit:mistkit-android`)](issues/MK-304-publish-maven-central.md) | Create new | `MK-303` | `platform:android`, `release`, `packaging` | [ ] |
| **MK-305** | 3B | [Sign & publish `BrightDigit.MistKit` `.nupkg` to NuGet.org (and GitHub Packages pre-release feed)](issues/MK-305-publish-nuget-and-github-packages.md) | Create new | `MK-303` | `platform:windows`, `release`, `packaging` | [ ] |
| **MK-306** | 3B | [Create `vcpkg` port (`mistkit`) & automate release SHA-512 version-bump PRs](issues/MK-306-vcpkg-port-and-automation.md) | Create new | `MK-303` | `platform:windows`, `release`, `packaging` | [ ] |
| **MK-401** | 4 | [Build `Examples/MistDemoAndroid` reference app (Kotlin, Jetpack Compose, Custom Tabs, Keystore)](issues/MK-401-example-mistdemo-android.md) | Create new | `MK-301` | `platform:android`, `examples` | [ ] |
| **MK-402** | 4 | [Build `Examples/MistDemoWindows` reference app (WinUI 3 C# .NET 8 + C++20 CLI sample)](issues/MK-402-example-mistdemo-windows.md) | Create new | `MK-302` | `platform:windows`, `examples` | [ ] |
| **MK-403** | 4 | [Author multi-platform developer docs (DocC, Dokka, NuGet/DocFX, OAuth callbacks & ADP guide)](issues/MK-403-multiplatform-developer-docs.md) | Create new *(closes `#486`)* | `MK-303`, `MK-401`, `MK-402` | `documentation`, `platform:android`, `platform:windows` | [ ] |

---

## Review Checklist & Reconciliations Against `main`

Items audited against `main` (`v1.0.0-beta.6`) that reviewers should sign off on before filing issues:

1. **`MK-102` (`#489`) is already implemented in `v1.0.0-beta.6`**: `openapi.yaml` (`ErrorResponse.redirectURL`), `CloudKitError.authenticationRequired(reason:redirectURL:)` + `CloudKitError.redirectURL`, and `CloudKitService+WebAuthSignIn.swift` (`fetchWebAuthSignInURL()`) are already in `Sources/MistKit/`. Action: verify `mistdemo` coverage and close `#489` instead of re-implementing.
2. **Windows CI runner constraint (`windows-2022` vs `windows-2025`)**: Per `.github/workflows/MistKit.yml`, `windows-2025`'s MSVC STL 14.52 currently breaks Swift builds (`STL1000` via `swift-crypto` requiring Clang 22). Swift-compiling Windows jobs (`MK-101`, `MK-104`, `MK-303`) must target `windows-2022` until a Swift toolchain with Clang 22 ships; consumer-only .NET/C++/vcpkg jobs (`MK-303` smoke step, `MK-306`, `MK-402`) can run on `windows-2025` with no Swift installed.
3. **`MK-101` (`#488`) CI state**: `build-windows` already dropped Swift 6.2 from the matrix rather than keeping `continue-on-error`. Completing `MK-101` restores Swift 6.2 to `build-windows`.
4. **`MK-103` coordination with `#474`**: Open issue `#474` (*Stream large CloudKit assets instead of buffering whole-file Data*) touches the exact same CDN upload boundary. Design `AssetTransport` so a streaming upload requirement can be added cleanly without breaking `MistKitFFI` callers.
5. **`MK-402` `fileChecksum` correction**: The original draft referenced *"SHA-256 `fileChecksum` verification (#466)"*. Per `AGENTS.md` and [`.agents/docs/research/asset-filechecksum.md`](../research/asset-filechecksum.md), `fileChecksum` is a 21-byte server-minted content address (`0x01` + 20-byte digest), not plaintext SHA-256; `MK-402` has been updated to verify server-minted `AssetUploadReceipt` / `fileChecksum` round-trip instead.
6. **`MK-403` DocC governance**: Top-level `docs/` was intentionally removed (see [`.agents/memory/project_docs_live_in_docc.md`](../../memory/project_docs_live_in_docc.md)). `MK-403` places SwiftPM/WebAuth/ADP guides in `Sources/MistKit/Documentation.docc/` and puts Android/Windows package getting-started docs inside `android/` and `dotnet/` instead of recreating top-level `docs/`.
7. **Phase 3B external prerequisites** (no blocker for Phases 1–3A):
   - Sonatype Central Portal verified `com.brightdigit` namespace + GPG key (`MK-304`)
   - NuGet.org `BrightDigit` prefix / Trusted Publishing OIDC policy (`MK-305`)
   - `brightdigit/vcpkg-registry` repository (`MK-306`)

---

## GitHub Label Mapping

The issue specs use existing `brightdigit/MistKit` labels wherever possible (`architecture`, `documentation`, `enhancement`, `library-api`, `testing`) plus 7 focused cross-platform labels created idempotently by [`create-issues.sh`](create-issues.sh):

| Label | Status | Color | Description |
| :--- | :--- | :--- | :--- |
| `platform:android` | New | `#3DDC84` | Android / Kotlin / NDK support |
| `platform:windows` | New | `#0078D4` | Windows / .NET / C++20 support |
| `ffi` | New | `#5319E7` | C-ABI (`MistKitFFI`) and native language bindings |
| `packaging` | New | `#FBCA04` | Native artifact packaging (`.aar`, `.nupkg`, SDK `.zip`, `vcpkg`) |
| `ci` | New | `#0E8A16` | GitHub Actions workflows and CI infrastructure |
| `release` | New | `#D93F0B` | Release automation and package registry publishing |
| `examples` | New | `#1D76DB` | Sample and reference applications |

---

## Executing as GitHub Issues

Use [`create-issues.sh`](create-issues.sh) when ready to file issues. It **defaults to dry-run mode** and never writes to GitHub unless `--apply` is passed:

```bash
# 1. Preview all label creations, existing-issue updates, and new issue creations
./.agents/docs/cross-platform/create-issues.sh

# 2. Preview or file a single phase at a time (recommended)
./.agents/docs/cross-platform/create-issues.sh --phase 1
./.agents/docs/cross-platform/create-issues.sh --phase 1 --apply

# 3. File all phases (creates missing labels idempotently, updates #488/#456/#457, skips #489, creates net-new issues)
./.agents/docs/cross-platform/create-issues.sh --apply
```

After filing a phase, record the resulting `#NNN` issue numbers in the Master Issue Breakdown Index table above so specs and GitHub stay linked.
