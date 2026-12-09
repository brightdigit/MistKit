# MistKit Android & Windows Roadmap — Part 2 (Phases 3B through 4)

> **Scope:** Automated package registry promotion and signing for Maven Central, NuGet.org, and `vcpkg` using the immutable artifacts produced in Phase 3A (Phase 3B), followed by production reference sample applications and multi-language developer documentation (Phase 4).
>
> **Prerequisite Document:** All tasks in this document build upon the Phase 3A downloadable release assets defined in `docs/roadmap/mistkit-cross-platform-phases-1-to-3a.md`.

---

## Epic Overview & Issue Breakdown Index

| Issue ID | Phase | Proposed GitHub Issue Title | Labels |
| :--- | :--- | :--- | :--- |
| **MK-304** | Phase 3B | Promote & GPG-sign Android artifacts to Maven Central (`com.brightdigit:mistkit-android`) | `platform:android`, `release`, `maven` |
| **MK-305** | Phase 3B | Sign & publish `BrightDigit.MistKit` `.nupkg` to NuGet.org (and GitHub Packages pre-release feed) | `platform:windows`, `release`, `nuget` |
| **MK-306** | Phase 3B | Create `vcpkg` port (`mistkit`) & automate release SHA-512 version-bump PRs | `platform:windows`, `cpp`, `vcpkg`, `release` |
| **MK-401** | Phase 4 | Build `Examples/MistDemoAndroid` reference app (Kotlin, Jetpack Compose, Custom Tabs, Keystore) | `platform:android`, `examples`, `kotlin` |
| **MK-402** | Phase 4 | Build `Examples/MistDemoWindows` reference app (WinUI 3 C# .NET 8 + C++20 CLI sample) | `platform:windows`, `examples`, `dotnet`, `cpp` |
| **MK-403** | Phase 4 | Author multi-platform developer docs (DocC, Dokka, NuGet/DocFX, OAuth callbacks & ADP guide) | `documentation`, `platform:android`, `platform:windows` |

---

## Phase 3B: Automated Package Registry Publishing

> **Design Principle — Build Once, Promote Everywhere:** Phase 3B **never recompiles** Swift, JNI, C#, or C++ code. Every publishing job downloads the verified, checksummed Phase 3A assets from the corresponding GitHub Release, validates `SHA256SUMS.txt` and GitHub build provenance, applies registry-required cryptographic signatures, and publishes idempotently.

### [MK-304] Promote & GPG-sign Android artifacts to Maven Central (`com.brightdigit:mistkit-android`)

**Context & Motivation**
Android developers expect one-line Gradle consumption (`implementation("com.brightdigit:mistkit-android:<version>")`) from `mavenCentral()`. Sonatype Central Portal requires verified `com.brightdigit` namespace ownership, complete POM metadata (`<licenses>`, `<scm>`, `<developers>`), a `-sources.jar`, a `-javadoc.jar` (generated via Dokka), detached ASCII-armored GPG `.asc` signatures, and `.md5`/`.sha1` checksums on every file in the deployment bundle.

**Required Repository Secrets / Setup**
* Verified `com.brightdigit` namespace in Sonatype Central Portal.
* GitHub `release` environment secrets: `MAVEN_CENTRAL_USERNAME`, `MAVEN_CENTRAL_TOKEN`, `GPG_SIGNING_KEY`, `GPG_SIGNING_PASSWORD`.

**Affected Files**
* `android/mistkit-android/build.gradle.kts` (Dokka javadoc jar, POM metadata, `signing` plugin configuration)
* `Scripts/publish-maven-central.sh` *(new)*
* `.github/workflows/publish-registries.yml` *(new)*

**Implementation Tasks**
1. Configure `org.jetbrains.dokka` in `android/mistkit-android/build.gradle.kts` so Phase 3A's `mistkit-android-m2repo-<ver>.zip` already includes `mistkit-android-<ver>-sources.jar`, `mistkit-android-<ver>-javadoc.jar`, `.module`, and compliant `.pom` metadata.
2. Write `Scripts/publish-maven-central.sh`:
   * Download `mistkit-android-m2repo-<ver>.zip` and `SHA256SUMS.txt` from the GitHub Release tag (`gh release download <tag>`).
   * Verify SHA-256 digest and `gh attestation verify`.
   * Generate detached GPG `.asc` signatures (`gpg --batch --yes --pinentry-mode loopback --detach-sign --armor`) and `.md5` / `.sha1` files for every artifact in `com/brightdigit/mistkit-android/<ver>/`.
   * Repackage the signed tree and upload via Sonatype Central Portal API (`POST https://central.sonatype.com/api/v1/publisher/upload?publishingType=AUTOMATIC`), polling deployment status until `PUBLISHED` (or `VALIDATED` when `dry_run=true` on `-beta` / `-rc` testing).
3. Wire `publish-maven-central` job into `.github/workflows/publish-registries.yml` triggered on `release: types: [published]` and manual `workflow_dispatch`.

**Acceptance Criteria**
- [ ] `dry_run` mode passes Sonatype Central Portal validation checks (`VALIDATED` state) with zero POM, Javadoc, checksum, or GPG signature errors.
- [ ] Published release resolves cleanly in a standalone Gradle project using only `repositories { google(); mavenCentral() }`.

---

### [MK-305] Sign & publish `BrightDigit.MistKit` `.nupkg` to NuGet.org (and GitHub Packages)

**Context & Motivation**
.NET and WinUI 3 developers install dependencies via `dotnet add package BrightDigit.MistKit`. Publishing from the immutable Phase 3A `.nupkg`/`.snupkg` using NuGet.org Trusted Publishing (GitHub OIDC) or scoped API keys—plus optional Authenticode signing for enterprise Windows SmartScreen/AppLocker policies—delivers frictionless installation with source-link debugging symbols.

**Required Repository Secrets / Setup**
* Reserved `BrightDigit` prefix / package ownership on NuGet.org.
* NuGet.org Trusted Publishing OIDC policy bound to `brightdigit/MistKit` (`publish-registries.yml`) or `NUGET_API_KEY` in the `release` GitHub environment.
* *(Optional)* Azure Trusted Signing / certificate secrets for Authenticode `.dll` & `.nupkg` signing.

**Affected Files**
* `dotnet/src/BrightDigit.MistKit/BrightDigit.MistKit.csproj` (NuGet package metadata, `PackageReadmeFile`, `PublishRepositoryUrl`, `EmbedUntrackedSources`, deterministic build properties)
* `Scripts/publish-nuget.ps1` *(new)*
* `.github/workflows/publish-registries.yml`

**Implementation Tasks**
1. Enrich `BrightDigit.MistKit.csproj` with complete NuGet metadata (`PackageId`, `Authors`, `PackageLicenseExpression` (`MIT`), `PackageProjectUrl`, `RepositoryUrl`, `PackageTags`, embedded NuGet `README.md`, and `Microsoft.SourceLink.GitHub`).
2. Write `Scripts/publish-nuget.ps1`:
   * Download `BrightDigit.MistKit.<ver>.nupkg`, `.snupkg`, and `SHA256SUMS.txt` from the GitHub Release and verify SHA-256 + provenance attestation.
   * If signing credentials are configured in the environment, sign the package (`dotnet nuget sign` with RFC 3161 timestamp server) and verify via `dotnet nuget verify --all`.
   * Push to GitHub Packages (`https://nuget.pkg.github.com/brightdigit/index.json`) for all tags (including pre-releases) and push to NuGet.org (`https://api.nuget.org/v3/index.json`) with `--skip-duplicate`.
3. Add a post-publish verification step waiting for NuGet indexing and running `dotnet add package BrightDigit.MistKit --version <ver>` in an isolated temp directory.

**Acceptance Criteria**
- [ ] Pre-release tags (`-beta.*`, `-rc.*`) automatically publish as NuGet pre-release versions without breaking stable channel consumers.
- [ ] `BrightDigit.MistKit` passes NuGet Package Explorer health checks (SourceLink, deterministic build, symbol package `.snupkg`, embedded README, and license).

---

### [MK-306] Create `vcpkg` port (`mistkit`) & automate release SHA-512 version-bump PRs

**Context & Motivation**
Native Windows C and C++20 developers predominantly consume third-party libraries via `vcpkg` (`vcpkg.json` manifest mode). Because Phase 3A already publishes prebuilt `MistKitFFI-windows-x64-<ver>.zip` and `MistKitFFI-windows-arm64-<ver>.zip` archives containing headers, `.lib` import libraries, Swift runtime `.dll`s, and `MistKitConfig.cmake`, a `vcpkg` binary-archive port lets C++ developers consume MistKit in seconds **without installing Swift on their build machines**.

**Affected Files**
* `packaging/vcpkg/ports/mistkit/vcpkg.json` *(new)*
* `packaging/vcpkg/ports/mistkit/portfile.cmake` *(new)*
* `packaging/vcpkg/ports/mistkit/usage` *(new)*
* `Scripts/update-vcpkg-port.py` *(new)*
* `.github/workflows/publish-registries.yml`

**Implementation Tasks**
1. Create the `mistkit` port template under `packaging/vcpkg/ports/mistkit/`:
   * Restrict `supports` expression in `vcpkg.json` to `"windows & (x64 | arm64) & !static & !uwp"`.
   * Author `portfile.cmake` using `vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)` and `vcpkg_download_distfile` selecting the `x64` or `arm64` Phase 3A GitHub Release `.zip` with verified `SHA512`, installing headers to `${CURRENT_PACKAGES_DIR}/include`, `MistKitFFI.lib` to `lib/`, `.dll`s to `bin/` (plus debug symbol routing), `MistKitConfig.cmake` to `share/mistkit/`, and `LICENSE` to `share/mistkit/copyright`.
2. Write `Scripts/update-vcpkg-port.py` to compute SHA-512 hashes of the released `.zip` assets, stamp `<ver>` and hashes into `packaging/vcpkg/ports/mistkit/`, and archive `mistkit-vcpkg-overlay-<ver>.zip` (attached to the GitHub Release for immediate `--overlay-ports` use).
3. Add a `validate-and-pr-vcpkg` CI job on `windows-2025` that tests `vcpkg install mistkit:x64-windows --overlay-ports=packaging/vcpkg/ports` and opens an automated PR against `brightdigit/vcpkg-registry` (and optionally prepares the upstream `microsoft/vcpkg` PR branch).

**Acceptance Criteria**
- [ ] `vcpkg install mistkit:x64-windows` and `mistkit:arm64-windows` succeed via `--overlay-ports` on a clean `windows-2025` runner with no Swift toolchain installed.
- [ ] Downstream CMake `find_package(MistKit CONFIG REQUIRED)` resolves `MistKit::MistKitFFI` and automatically deploys runtime DLLs via `vcpkg` applocal copy on build.

---

## Phase 4: Sample Applications & Developer Documentation

### [MK-401] Build `Examples/MistDemoAndroid` reference app (Kotlin + Jetpack Compose)

**Context & Motivation**
Mirrors `Examples/MistDemo`'s `MistDemoApp` capabilities on Android so Kotlin developers have a production blueprint for CloudKit Web Services authentication, asset handling, incremental zone sync, and iCloud Advanced Data Protection (ADP) error UX.

**Affected Files**
* `Examples/MistDemoAndroid/**` *(new standalone Gradle project consuming `com.brightdigit:mistkit-android` or local `m2repo` override)*
* `.github/workflows/examples.yml`

**Implementation Tasks**
1. Scaffold a single-activity Jetpack Compose app (`minSdk = 28`, `targetSdk = 35`) using `Note` records matching `Examples/MistDemo/Sources/MistDemoApp/Models/Note.swift`.
2. Implement end-to-end CloudKit Web Auth:
   * Public database read without sign-in (`APICredentials(apiToken)`).
   * "Sign in with iCloud" flow calling `fetchWebAuthSignInUrl()`, opening Chrome Custom Tabs, handling the App Link / deep-link redirect callback (`ckWebAuthToken`), and persisting rotated tokens in `KeystoreTokenStorage`.
3. Demonstrate private database custom zone creation, `Note` CRUD, image `Asset` upload/download, and incremental `fetchRecordZoneChanges` backed by persisted sync tokens.
4. Implement dedicated error handling UI for `CloudKitException.AccessDeniedException` when `isAdvancedDataProtectionDisabled == true` (explaining Apple's Web Services ADP limitation clearly to end users).
5. Add an Android build check to `.github/workflows/examples.yml`.

**Acceptance Criteria**
- [ ] `Examples/MistDemoAndroid` builds cleanly in CI (`./gradlew assembleDebug testDebugUnitTest`) against the locally built `m2repo` artifact.
- [ ] Includes a self-contained `Examples/MistDemoAndroid/README.md` covering CloudKit Console API Token callback setup and `local.properties` configuration.

---

### [MK-402] Build `Examples/MistDemoWindows` reference app (WinUI 3 C# + C++20 CLI)

**Context & Motivation**
Provides Windows desktop and native systems developers with working reference code for both managed C# (WinUI 3 / .NET 8) and unmanaged C++20 (`mistkit.hpp`).

**Affected Files**
* `Examples/MistDemoWindows/MistDemoWinUI/**` *(new WinUI 3 / .NET 8 app)*
* `Examples/MistDemoWindows/MistDemoCppCli/**` *(new CMake C++20 CLI)*
* `.github/workflows/examples.yml`

**Implementation Tasks**
1. Build `MistDemoWinUI` (WinUI 3 / Windows App SDK, .NET 8):
   * Uses `LoopbackWebAuthAuthenticator` (`http://127.0.0.1:<port>/callback`) + system browser launch to capture `ckWebAuthToken` and persist rotated tokens via `PasswordVaultTokenStorage` / `DpapiTokenStorage`.
   * Demonstrates `Note` listing, creation, modification, binary asset upload with SHA-256 `fileChecksum` verification (#466), `IAsyncEnumerable` zone change sync, `CancellationToken` cancellation, and ADP warning banners.
2. Build `MistDemoCppCli` (`CMakeLists.txt` + `main.cpp` using `mistkit.hpp`):
   * Demonstrates public database query and record lookup from pure C++20 linked against the Phase 3A `MistKitFFI-windows-x64` SDK package.
3. Add a `windows-2025` build verification job to `.github/workflows/examples.yml`.

**Acceptance Criteria**
- [ ] Both `MistDemoWinUI` (`dotnet build -c Release`) and `MistDemoCppCli` (`cmake --build`) compile cleanly on `windows-2025` in `.github/workflows/examples.yml`.

---

### [MK-403] Author multi-platform developer docs (DocC, Dokka, NuGet/DocFX, OAuth & ADP guide)

**Context & Motivation**
MistKit maintains high-bar documentation in `Sources/MistKit/Documentation.docc/` (per repository governance, user-facing Swift docs live in DocC). Expanding MistKit to Android and Windows requires clear platform guides covering SwiftPM cross-compilation, native `.aar`/`.nupkg`/`vcpkg` installation, CloudKit Console OAuth callback topology, APK/MSIX binary size optimization, and security boundaries.

**Affected Files**
* `Sources/MistKit/Documentation.docc/Articles/AndroidAndWindowsSwiftPM.md` *(new)*
* `Sources/MistKit/Documentation.docc/Articles/NonDarwinWebAuthentication.md` *(new)*
* `docs/android/GETTING_STARTED.md` *(new — linked from Dokka & Maven README)*
* `docs/windows/GETTING_STARTED.md` *(new — bundled in NuGet `README.md` & C++ SDK)*
* `README.md`

**Implementation Tasks**
1. **DocC Articles (for SwiftPM Developers on Android & Windows):**
   * Toolchain matrix, Swift 6.3 Android SDK cross-compilation commands, Windows Schannel TLS behavior vs. `AndroidCABootstrap`, and why `ServerToServerAuthManager` private keys must remain strictly on server/CLI hosts (never bundled in Android APKs or Windows desktop installers).
2. **CloudKit Web Authentication & ADP Architecture Guide:**
   * Step-by-step CloudKit Console walkthrough for creating an API Token with **URL Redirect** (`https://` App Links / loopback `127.0.0.1` / stateless redirect trampoline) vs. **Post Message** (WebView2 virtual host / Android `WebViewAssetLoader`).
   * Explicit documentation of rotated `X-Apple-CloudKit-Web-Auth-Token` persistence requirements and Apple's iCloud **Advanced Data Protection (ADP)** third-party web access restriction (#486).
3. **Native Packaging & Size Optimization Guides (`docs/android/` & `docs/windows/`):**
   * Consuming standalone Phase 3A artifacts (offline `m2repo.zip`, local `.nupkg`, CMake `.zip`) vs. Phase 3B registries (Maven Central, NuGet.org, `vcpkg`).
   * Android App Bundle (`.aab`) ABI splits (`arm64-v8a` vs `x86_64`), 16 KB page-size compliance, R8 rules, and Windows MSIX vs. unpackaged Visual C++ Redistributable (`vcruntime140.dll`) requirements.

**Acceptance Criteria**
- [ ] `swift package generate-documentation` builds the updated DocC catalog with zero broken symbol links or warnings.
- [ ] Dokka (Android) and NuGet embedded `README.md` render cleanly and link to working sample code in `Examples/MistDemoAndroid` and `Examples/MistDemoWindows`.