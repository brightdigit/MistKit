# [MK-403] Author multi-platform developer docs (DocC, Dokka, NuGet/DocFX, OAuth callbacks & ADP guide)

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-403` |
| **Phase** | Phase 4 — Sample Applications & Developer Documentation |
| **GitHub Action** | Create new issue *(closes `#486`)* |
| **Blocked By** | [`MK-303`](MK-303-native-artifacts-ci-and-release.md), [`MK-401`](MK-401-example-mistdemo-android.md), [`MK-402`](MK-402-example-mistdemo-windows.md) |
| **Unblocks** | None |
| **Labels** | `documentation`, `platform:android`, `platform:windows` |

---

## Context & Motivation

MistKit maintains user-facing Swift documentation in `Sources/MistKit/Documentation.docc/` (per [`.agents/memory/project_docs_live_in_docc.md`](../../../memory/project_docs_live_in_docc.md), do **not** recreate a top-level `docs/` directory). Expanding MistKit to Android and Windows requires clear platform guides covering SwiftPM cross-compilation, native `.aar`/`.nupkg`/`vcpkg` installation, CloudKit Console OAuth callback topology, APK/MSIX binary size optimization, and security boundaries (including Apple's Advanced Data Protection third-party web-auth limitation tracked in `#486`).

## Affected Files

- `Sources/MistKit/Documentation.docc/AndroidAndWindowsSwiftPM.md` *(new DocC article)*
- `Sources/MistKit/Documentation.docc/NonDarwinWebAuthentication.md` *(new DocC article)*
- `android/GETTING_STARTED.md` *(new — linked from Dokka & Maven README)*
- `dotnet/GETTING_STARTED.md` *(new — bundled in NuGet `README.md` & C++ SDK `.zip`)*
- `README.md`

## Implementation Tasks

1. **DocC Articles (for SwiftPM Developers on Android & Windows):**
   - Toolchain matrix, Swift 6.3 Android SDK cross-compilation commands, Windows Schannel TLS behavior vs. `AndroidCABootstrap`, and why `ServerToServerAuthManager` private keys must remain strictly on server/CLI hosts (never bundled in Android APKs or Windows desktop installers).
2. **CloudKit Web Authentication & ADP Architecture Guide (DocC):**
   - Step-by-step CloudKit Console walkthrough for creating an API Token with **URL Redirect** (`https://` App Links / loopback `127.0.0.1` / stateless redirect trampoline) vs. **Post Message** (WebView2 virtual host / Android `WebViewAssetLoader`).
   - Explicit documentation of rotated `X-Apple-CloudKit-Web-Auth-Token` persistence requirements and Apple's iCloud **Advanced Data Protection (ADP)** third-party web access restriction (`#486`; cross-reference [`.agents/docs/research/adp-web-auth-signin.md`](../../research/adp-web-auth-signin.md) and existing `WhatCloudKitGotWrong` DocC article rather than duplicating).
3. **Native Packaging & Size Optimization Guides (`android/GETTING_STARTED.md` & `dotnet/GETTING_STARTED.md`):**
   - Consuming standalone Phase 3A artifacts (offline `m2repo.zip`, local `.nupkg`, CMake `.zip`) vs. Phase 3B registries (Maven Central, NuGet.org, `vcpkg`).
   - Android App Bundle (`.aab`) ABI splits (`arm64-v8a` vs `x86_64`), 16 KB page-size compliance, R8 rules, and Windows MSIX vs. unpackaged Visual C++ Redistributable (`vcruntime140.dll`) requirements.

## Acceptance Criteria

- [ ] DocC catalog compiles with zero warnings using the symbol-graph + `docc convert` recipe in [`.agents/memory/project_docs_live_in_docc.md`](../../../memory/project_docs_live_in_docc.md), with all Swift code samples copied from current source.
- [ ] No top-level `docs/` directory is recreated.
- [ ] Dokka (Android) and NuGet embedded `README.md` render cleanly and link to working sample code in `Examples/MistDemoAndroid` and `Examples/MistDemoWindows`.
- [ ] Closes `#486` once the ADP guidance is merged.

## Related Issues & References

- Blocked by: [`MK-303`](MK-303-native-artifacts-ci-and-release.md), [`MK-401`](MK-401-example-mistdemo-android.md), [`MK-402`](MK-402-example-mistdemo-windows.md)
- Existing issue: `#486` (*Advanced Data Protection accounts cannot obtain a CloudKit web-auth token — document and track*)
- Research: [`.agents/docs/research/adp-web-auth-signin.md`](../../research/adp-web-auth-signin.md)
- Memory: [`.agents/memory/project_docs_live_in_docc.md`](../../../memory/project_docs_live_in_docc.md)
- Roadmap index: [`../README.md`](../README.md)
