# MistKit Android & Windows Roadmap — Part 1 (Phases 1 through 3A)

> **Scope:** SwiftPM runtime & CI parity on Android and Windows (Phase 1), shared C-ABI (`MistKitFFI`) and native Kotlin / C# / C++20 bindings (Phase 2), and standalone downloadable binary artifacts (`.aar`, local Maven `.zip`, `.nupkg`, C/C++ SDK `.zip`) attached to CI and GitHub Releases without requiring external registry credentials (Phase 3A).
>
> **Companion Document:** See `docs/roadmap/mistkit-cross-platform-phases-3b-to-4.md` for package registry publishing (Maven Central, NuGet.org, `vcpkg`), sample applications, and multi-language documentation.

---

## Epic Overview & Issue Breakdown Index

| Issue ID | Phase | Proposed GitHub Issue Title | Labels |
| :--- | :--- | :--- | :--- |
| **MK-101** | Phase 1 | Split `MistKitTests` to resolve Windows Swift 6.2 compiler emission abort (#488) | `platform:windows`, `ci`, `testing` |
| **MK-102** | Phase 1 | Preserve `redirectURL` in `ErrorResponse` & `CloudKitError.authenticationRequired` (#489) | `openapi`, `authentication`, `enhancement` |
| **MK-103** | Phase 1 | Decouple CDN asset HTTP execution via `AssetTransport` & add Android CA store bootstrap | `platform:android`, `networking` |
| **MK-104** | Phase 1 | Validate Android NDK minimum API floor (API 28 vs API 33) and live Windows/Android E2E CI (#456) | `platform:android`, `platform:windows`, `ci` |
| **MK-201** | Phase 2 | Introduce `CMistKitFFI` and `MistKitFFI` dynamic C-ABI targets without `unsafeFlags` | `ffi`, `architecture` |
| **MK-202** | Phase 2 | Build `mistkit-android` Kotlin library (JNI bridge, Coroutines/Flow, `OkHttp` transport, Keystore auth) | `platform:android`, `kotlin`, `ffi` |
| **MK-203** | Phase 2 | Build `BrightDigit.MistKit` .NET 8+ library (`LibraryImport`, NativeAOT, DPAPI/PasswordVault, C++20 header) | `platform:windows`, `dotnet`, `cpp`, `ffi` |
| **MK-301** | Phase 3A | Create Android standalone `.aar` and offline `m2repo.zip` packaging & runtime verification scripts | `platform:android`, `packaging`, `ci` |
| **MK-302** | Phase 3A | Create Windows `.nupkg` and standalone C/C++ SDK `.zip` (`win-x64`, `win-arm64`) packaging scripts | `platform:windows`, `packaging`, `ci` |
| **MK-303** | Phase 3A | Add `native-artifacts.yml` PR smoke-test workflow & automated GitHub Release asset uploader | `ci`, `release`, `packaging` |

---

## Phase 1: SwiftPM Runtime Parity, Core Fixes & Live CI Verification

### [MK-101] Split `MistKitTests` to resolve Windows Swift 6.2 compiler emission abort

**Context & Motivation**
In `.github/workflows/MistKit.yml`, `build-windows` (`windows-2022` and `windows-2025`) currently masks Swift 6.2 failures via `continue-on-error: ${{ matrix.swift.version == 'swift-6.2-release' }}` (tracked in #488 and `.claude/docs/research/windows-6.2-ci-failure-462.md`). `MistKit` and `MistKitOpenAPI` compile cleanly, but `MistKitTests` (261 files, ~25,649 lines) exceeds the Windows Swift 6.2 frontend IR/symbol emission ceiling and aborts silently at link/emit step `[1194/1203]`. Existing `#if !(os(Windows) && compiler(>=6.2) && compiler(<6.3))` body gates are no longer sufficient.

**Affected Files**
* `Package.swift`
* `Tests/MistKitTests/**`
* `.github/workflows/MistKit.yml`

**Implementation Tasks**
1. Extract shared test mocks, fixtures, and `Platform` helpers into an internal test-support target `Tests/MistKitTestSupport`.
2. Split `Tests/MistKitTests` into two balanced test targets (each `< 13,500` lines):
   * `Tests/MistKitCoreTests` (`Models/`, `Authentication/`, `OpenAPI/`, `FieldValue` conversions, `Extensions/`).
   * `Tests/MistKitServiceTests` (`CloudKitService/` operations, middleware integration, pagination, error mapping).
3. Remove all `#if !(os(Windows) && compiler(>=6.2) && compiler(<6.3))` conditional blocks and `.disabled(if: Platform.isWindowsSwift62)` annotations across `FieldValueConversionTests+Lists.swift`, `AuthenticationMiddlewareTests+TokenRotation.swift`, `RecordOperationConversionTests+EncryptedValidation`, and `LoggingMiddlewareTests+DebugBodyReplay`.
4. Remove `continue-on-error` from the `build-windows` matrix in `.github/workflows/MistKit.yml`.

**Acceptance Criteria**
- [ ] `swift test` passes 100% of unit tests on `windows-2022` and `windows-2025` across Swift `6.1-RELEASE`, `6.2-RELEASE`, and `6.3-RELEASE` with zero skipped Swift 6.2 suites.
- [ ] `.github/workflows/MistKit.yml` has no `continue-on-error` workaround on Windows jobs.
- [ ] `./Scripts/lint.sh` and `check-unsafe-flags.yml` pass without warnings.

---

### [MK-102] Preserve `redirectURL` in `ErrorResponse` & `CloudKitError.authenticationRequired`

**Context & Motivation**
Outside Apple platforms, `CKFetchWebAuthTokenOperation` is unavailable. Android and Windows clients must initiate CloudKit Web Services sign-in by calling a user-authenticated endpoint (e.g., `/users/current`) with `ckAPIToken`, receiving HTTP `421 AUTHENTICATION_REQUIRED`, and opening the returned `redirectURL` in the user's browser. Currently (#489), `openapi.yaml` omits `redirectURL` on top-level `ErrorResponse`, and `CloudKitError.swift` drops it when mapping `authenticationRequired`.

**Affected Files**
* `Sources/MistKit/openapi.yaml` (or root OpenAPI spec input consumed by `Scripts/generate-openapi.sh`)
* `Sources/MistKitOpenAPI/**` (regenerated via script — never hand-edited)
* `Sources/MistKit/CloudKitService/CloudKitError.swift`
* `Sources/MistKit/CloudKitService/CloudKitService+UserOperations.swift` (or new `+WebAuth.swift`)

**Implementation Tasks**
1. Add `redirectURL` (`type: string`, optional) to `components.schemas.ErrorResponse` in `openapi.yaml`.
2. Run `./Scripts/generate-openapi.sh` and verify `check-generated-openapi.yml` cleanliness.
3. Update `CloudKitError.authenticationRequired(reason: String?, redirectURL: URL?)` (providing pattern-matching clarity and preserving `Sendable`, `Equatable`, and `LocalizedError` descriptions).
4. Add a first-class helper on `CloudKitService`:
   ```swift
   public func fetchWebAuthSignInURL() async throws(CloudKitError) -> URL
   ```
   which calls `fetchCurrentUserInfo()` with API-token credentials and extracts `redirectURL` from the expected `421 AUTHENTICATION_REQUIRED` response.
5. Add unit tests verifying `redirectURL` extraction, malformed URL handling, and already-authenticated behavior.

**Acceptance Criteria**
- [ ] `check-generated-openapi.yml` passes with regenerated `MistKitOpenAPI` sources.
- [ ] `CloudKitError.authenticationRequired` exposes `redirectURL: URL?` populated from HTTP `421` JSON payloads.
- [ ] `CloudKitService.fetchWebAuthSignInURL()` returns the exact Apple sign-in `URL` under unit tests and in `mistdemo`.

---

### [MK-103] Decouple CDN asset HTTP execution via `AssetTransport` & add Android CA store bootstrap

**Context & Motivation**
1. `CloudKitService+AssetUpload.swift` bypasses `OpenAPIRuntime.ClientTransport` when uploading raw asset bytes to pre-signed CDN `uploadURL`s (so CloudKit auth headers/query tokens are not leaked to third-party CDN hosts). However, hardcoding `URLSession` prevents Android (`OkHttp`) and Windows (`HttpClient`) native consumers from routing CDN uploads through the host OS network stack.
2. On Android, `FoundationNetworking`'s `libcurl` expects a PEM file bundle (e.g., `/etc/ssl/certs/ca-certificates.crt`), whereas Android stores system roots as individual DER certificates under `/apex/com.android.conscrypt/cacerts` or `/system/etc/security/cacerts`. Pure-Swift Android CLI/SwiftPM targets fail TLS verification unless `SSL_CERT_FILE` is bootstrapped.

**Affected Files**
* `Sources/MistKit/CloudKitService/AssetTransport.swift` *(new)*
* `Sources/MistKit/CloudKitService/URLSessionAssetTransport.swift` *(new)*
* `Sources/MistKit/CloudKitService/CloudKitService.swift`
* `Sources/MistKit/CloudKitService/CloudKitService+AssetUpload.swift`
* `Sources/MistKit/Platform/AndroidCABootstrap.swift` *(new)*

**Implementation Tasks**
1. Define `public protocol AssetTransport: Sendable` with `func upload(data: Data, to url: URL, contentType: String?) async throws -> (Data, HTTPResponse)`.
2. Provide `URLSessionAssetTransport` gated by `#if !os(WASI)` as the default parameter in `CloudKitService` initializers so existing Swift callers experience zero source breakage.
3. Add `AndroidCABootstrap.configureSystemCAStoreIfNeeded(cacheDirectory: URL)` gated by `#if os(Android)` that concatenates readable DER/PEM certs from `/apex/com.android.conscrypt/cacerts` and `/system/etc/security/cacerts` into a cached `cacert.pem` and sets `SSL_CERT_FILE` if unset.
4. Add unit tests using a mock `AssetTransport` to test CDN 200/4xx/5xx responses without real sockets.

**Acceptance Criteria**
- [ ] `CloudKitService` accepts a custom `any AssetTransport` alongside `any ClientTransport`, defaulting seamlessly to `URLSessionAssetTransport` on `!os(WASI)`.
- [ ] `AndroidCABootstrap` compiles cleanly under Android cross-compilation (`aarch64` and `x86_64`) without `unsafeFlags`.

---

### [MK-104] Validate Android NDK minimum API floor (API 28+) & live Windows/Android E2E CI

**Context & Motivation**
`MistKit` currently documents and tests Android API 33 and API 34, and live CloudKit E2E tests (`MistDemo-Integration.yml`) only execute on Linux/macOS. Lowering the validated Android NDK floor to **API 28 (Android 9)** (the floor of the official Swift 6.3 Android SDK) expands commercial Android device coverage from ~75% to >95%, while running live `mistdemo` public/private smoke tests on Windows and Android closes #456.

**Affected Files**
* `.github/workflows/MistKit.yml`
* `.github/workflows/MistDemo-Integration.yml`
* `README.md` / DocC platform support tables

**Implementation Tasks**
1. Add Android API 28 (`aarch64-unknown-linux-android28` / `x86_64-unknown-linux-android28`) to the Swift 6.3 Android build check in `MistKit.yml` (retaining API 33/34 emulator runs) and document the exact minimum supported API level.
2. Add a `windows-2025` job to `MistDemo-Integration.yml` running `swift run mistdemo test-public` (verifying Windows Schannel TLS, `ServerToServerAuthManager` ECDSA P-256 signing, and CDN asset upload).
3. Add an `android-emulator-integration` job to `MistDemo-Integration.yml` (`workflow_dispatch` + scheduled/release gate) that pushes a cross-compiled `mistdemo` binary to an API 34 emulator via `adb push`, initializes `AndroidCABootstrap`, and executes `mistdemo test-public`.

**Acceptance Criteria**
- [ ] Live HTTPS requests against `api.apple-cloudkit.com` succeed on both `windows-2025` and the Android emulator in `MistDemo-Integration.yml`.
- [ ] Minimum supported Android API level (API 28 or documented toolchain floor) is enforced in CI.

---

## Phase 2: Shared C-ABI Facade (`MistKitFFI`) & Native Language Bindings

### [MK-201] Introduce `CMistKitFFI` and `MistKitFFI` dynamic C-ABI targets without `unsafeFlags`

**Context & Motivation**
Both Android (Kotlin via JNI) and Windows (C# via `[LibraryImport]` P/Invoke and C++20 via RAII header) need a stable, Swift-ABI-independent boundary. Exporting mangled Swift symbols on Windows hits the PE/COFF 65,535 symbol export limit, and `@_cdecl` cannot directly decorate `async` or throwing Swift methods. Moreover, `check-unsafe-flags.yml` forbids `unsafeFlags` in `Package.swift`.

**Affected Files**
* `Package.swift`
* `Sources/CMistKitFFI/include/mistkit_ffi.h` *(new)*
* `Sources/MistKitFFI/MistKitFFI.def` *(new — Windows module definition file)*
* `Sources/MistKitFFI/exports.map` *(new — ELF version script for Android)*
* `Sources/MistKitFFI/*.swift` *(new — handle table, JSON DTO marshaling, external transport & token callbacks)*
* `Tests/MistKitFFITests/**` *(new)*

**Implementation Tasks**
1. Add `.library(name: "MistKitFFI", type: .dynamic, targets: ["MistKitFFI"])`, `CMistKitFFI`, `MistKitFFI`, and `MistKitFFITests` to `Package.swift` with zero `unsafeFlags`.
2. Define C99 ABI types in `mistkit_ffi.h`:
   * `mk_buffer_t { const uint8_t* data; size_t len; }` and `mk_buffer_free(mk_buffer_t)` (ensuring allocations on Swift's CRT heap are always freed inside Swift).
   * `mk_service_handle_t` and `mk_task_handle_t` (`uint64_t` opaque IDs backed by a `Mutex`-protected handle registry).
   * `mk_http_transport_vtable_t` allowing host platforms (`OkHttp` on Android, `HttpClient` on .NET, or `NULL` for default `URLSessionTransport`) to execute OpenAPI and CDN asset HTTP requests natively.
   * `mk_token_rotation_fn` callback forwarding `AdaptiveTokenManager` `X-Apple-CloudKit-Web-Auth-Token` rotations to native OS secure storage.
   * `mk_completion_fn` async callback + `mk_task_cancel(mk_task_handle_t)` wired to Swift `Task.cancel()`.
3. Implement `@_cdecl` entry points covering service lifecycle, `mk_fetch_web_auth_signin_url`, record CRUD (`query`, `lookup`, `modify`), zone operations, change-tracking (`fetchDatabaseChanges`, `fetchRecordZoneChanges`), user discovery, subscriptions, and asset upload.
4. Author `MistKitFFI.def` (Windows) and `exports.map` (Android) restricting exported symbols strictly to `mk_*`.

**Acceptance Criteria**
- [ ] `check-unsafe-flags.yml` passes cleanly.
- [ ] `MistKitFFITests` verifies service creation, mocked HTTP transport injection, JSON round-tripping of all 12 CloudKit `FieldValue` variants, structured error serialization (all 14 `CloudKitError` cases + ADP detection), token rotation callbacks, and mid-flight task cancellation on macOS, Linux, Windows, and Android.

---

### [MK-202] Build `mistkit-android` Kotlin library (JNI bridge, Coroutines, `OkHttp`, Keystore)

**Context & Motivation**
Android developers expect an idiomatic Kotlin-first library using `suspend` functions, `Flow<RecordInfo>`, `okhttp3.OkHttpClient` (honoring Android `network_security_config.xml`, system/enterprise CAs, and removing the need to bundle `libcurl.so` + `libFoundationNetworking.so`), Chrome Custom Tabs sign-in, and Jetpack DataStore + Android Keystore token storage.

**Affected Files**
* `android/settings.gradle.kts`, `android/build.gradle.kts` *(new)*
* `android/mistkit-android/build.gradle.kts` *(new)*
* `android/mistkit-android/consumer-rules.pro` *(new)*
* `android/mistkit-android/src/main/cpp/mistkit_jni.c` *(new)*
* `android/mistkit-android/src/main/kotlin/com/brightdigit/mistkit/**` *(new)*
* `android/mistkit-android/src/test/**` and `src/androidTest/**` *(new)*

**Implementation Tasks**
1. Write `mistkit_jni.c` (~300 lines C11) bridging `com.brightdigit.mistkit.internal.NativeBridge` `external` methods to `mistkit_ffi.h`, caching `JavaVM*` in `JNI_OnLoad` and dispatching async completions back to Kotlin `CancellableContinuation`.
2. Implement `OkHttpBridge` adapting `okhttp3.OkHttpClient` (`Call.enqueue` + cancellation) to `mk_http_transport_vtable_t`.
3. Implement Kotlin public API (`com.brightdigit.mistkit`):
   * `CloudKitService` (`AutoCloseable`) with `suspend` methods and `Flow` pagination helpers.
   * `kotlinx.serialization` models for `RecordInfo`, `ZoneInfo`, `FieldValue` (`sealed interface`), `QueryFilter`, and `AssetUploadReceipt`.
   * `sealed class CloudKitException : Exception()` mapping all `CloudKitError` cases, including `AuthenticationRequiredException(reason, redirectUri)` and `AccessDeniedException.isAdvancedDataProtectionDisabled`.
   * `KeystoreTokenStorage` (AES-256-GCM via Android Keystore + debounced DataStore persistence for rotated `ckWebAuthToken`s) and `MistKitWebAuth` (Chrome Custom Tabs launcher + deep-link callback parser).
4. Configure R8/ProGuard `consumer-rules.pro` preserving JNI callback entry points.

**Acceptance Criteria**
- [ ] Kotlin unit tests and Android Emulator `connectedDebugAndroidTest` pass for JNI lifecycle, coroutine cancellation (`job.cancel()` cancels Swift `Task` and `OkHttp` call), `FieldValue` serialization, and token rotation persistence.
- [ ] `libFoundationNetworking.so` and `libcurl.so` are not required when `OkHttpBridge` is active.

---

### [MK-203] Build `BrightDigit.MistKit` .NET 8+ library (`LibraryImport`, DPAPI, C++20 header)

**Context & Motivation**
Windows developers build across C# (.NET 8+, WinUI 3, WPF, ASP.NET Core, Console) and native C++20. Using `.NET 8` `[LibraryImport]` source generation + `System.Text.Json` `JsonSerializerContext` ensures full NativeAOT and trimming support, while a single header-only C++20 wrapper (`mistkit.hpp`) unlocks native Win32/C++ consumers over the exact same `MistKitFFI.dll`.

**Affected Files**
* `dotnet/BrightDigit.MistKit.sln` *(new)*
* `dotnet/src/BrightDigit.MistKit/BrightDigit.MistKit.csproj` *(new)*
* `dotnet/src/BrightDigit.MistKit/**.cs` *(new)*
* `dotnet/src/BrightDigit.MistKit/buildTransitive/BrightDigit.MistKit.targets` *(new)*
* `dotnet/native/include/mistkit.hpp` *(new)*
* `dotnet/tests/BrightDigit.MistKit.Tests/**` *(new)*
* `cmake/tests/cpp_smoke_test.cpp` *(new)*

**Implementation Tasks**
1. Implement `NativeMethods.cs` using `[LibraryImport("MistKitFFI", StringMarshalling = StringMarshalling.Utf8)]` and `SafeHandle` wrappers (`MistKitServiceSafeHandle`) guaranteeing `mk_service_destroy` and `mk_buffer_free` deterministic cleanup.
2. Implement `HttpClientTransportBridge` routing `mk_http_transport_vtable_t` through `System.Net.Http.HttpClient`.
3. Implement C# public surface (`BrightDigit.MistKit`):
   * `CloudKitService : IDisposable` with `Task<T>` async methods accepting `CancellationToken` (registering `token.Register(() => mk_task_cancel(handle))`) and `IAsyncEnumerable<RecordInfo>` paginators.
   * Immutable `record` DTOs (`RecordInfo`, `FieldValue` polymorphic hierarchy via `[JsonPolymorphic]`, `CloudKitException` hierarchy with `IsAdvancedDataProtectionBlocked`).
   * `DpapiTokenStorage` (`ProtectedData.Protect` for unpackaged .NET apps), `PasswordVaultTokenStorage` (for MSIX/WinUI 3), and `LoopbackWebAuthAuthenticator` (`127.0.0.1` ephemeral HTTP callback listener + system browser launch).
4. Write `mistkit.hpp` providing zero-dependency C++20 RAII wrappers (`mistkit::buffer`, `mistkit::service`, `std::future` / callback async invocations) over `mistkit_ffi.h`.
5. Add MSBuild `BrightDigit.MistKit.targets` so unpackaged WinUI 3 and native C++ MSBuild projects automatically copy `runtimes/win-$(Platform)/native/*.dll` to `$(TargetDir)`.

**Acceptance Criteria**
- [ ] `dotnet test` passes all xUnit tests on Windows (`x64`, NativeAOT publish verification enabled via `<IsAotCompatible>true</IsAotCompatible>`).
- [ ] CMake C++20 smoke test compiles cleanly under MSVC (`/std:c++20 /W4 /WX`) and executes service creation, mock query, and clean destruction with zero leaks.

---

## Phase 3A: Standalone Downloadable Artifacts & Local Drop-In Use

> **Design Principle:** Phase 3A requires **zero external registry accounts, API tokens, or GPG/Authenticode keys**. Every PR and tagged GitHub Release produces ready-to-use files that developers can download and drop straight into Android Studio, Visual Studio / `dotnet`, or CMake.

### [MK-301] Create Android standalone `.aar` and offline `m2repo.zip` packaging scripts

**Context & Motivation**
Dropping a bare `.aar` into `app/libs/` works for quick testing, but Gradle ignores transitive POM dependencies on flat `.aar` files. Producing **both** `mistkit-android-<ver>.aar` and `mistkit-android-m2repo-<ver>.zip` (a zip of a local Maven repository folder) gives local/offline Android developers full transitive dependency resolution (`okhttp`, `kotlinx-serialization`, `datastore`) with a single `maven { url = uri("./local-m2") }` line, while guaranteeing 16 KB ELF page alignment (required for Android 15+ / Google Play) and complete Swift `.so` runtime bundling.

**Affected Files**
* `Scripts/package-android-artifacts.sh` *(new)*
* `Scripts/bundle-android-runtime.py` *(new)*
* `android/mistkit-android/build.gradle.kts` (`maven-publish` local folder repository target)

**Implementation Tasks**
1. Write `Scripts/package-android-artifacts.sh`:
   * Cross-compile `MistKitFFI` (`-c release`) for `aarch64-unknown-linux-android33` (or `android28` per MK-104) → `arm64-v8a` and `x86_64-unknown-linux-android33` → `x86_64` passing `-Xlinker -z -Xlinker max-page-size=16384 -Xlinker --gc-sections -Xlinker --version-script=Sources/MistKitFFI/exports.map`.
2. Write `Scripts/bundle-android-runtime.py`:
   * Inspect `libMistKitFFI.so` recursively with `llvm-readelf -d` (`NEEDED` tags).
   * Copy every required Swift Android SDK `.so` (`libswiftCore.so`, `libswift_Concurrency.so`, `libFoundation.so`, `libFoundationEssentials.so`, `libFoundationInternationalization.so`, `libdispatch.so`, `libBlocksRuntime.so`, etc.) and NDK `libc++_shared.so` into `jniLibs/<abi>/`.
   * Assert **zero** unresolved non-system `.so` dependencies and verify 16 KB (`0x4000`) `LOAD` segment alignment via `llvm-readelf -l` on all bundled `.so` files.
3. Run `./gradlew :mistkit-android:assembleRelease :mistkit-android:publishReleasePublicationToLocalFolderRepository` and output:
   * `dist/mistkit-android-<ver>.aar`
   * `dist/mistkit-android-m2repo-<ver>.zip`

**Acceptance Criteria**
- [ ] `bundle-android-runtime.py` exits non-zero if any transitive Swift `.so` is missing or if any `.so` violates 16 KB page alignment.
- [ ] Both `dist/mistkit-android-<ver>.aar` and `dist/mistkit-android-m2repo-<ver>.zip` are generated reproducibly on `ubuntu-24.04`.

---

### [MK-302] Create Windows `.nupkg` & standalone C/C++ SDK `.zip` (`win-x64`, `win-arm64`) packaging scripts

**Context & Motivation**
Target Windows end-user machines do not have the Swift toolchain installed. Packaging must bundle the exact matching Swift for Windows runtime DLLs alongside `MistKitFFI.dll` for both `x64` and `arm64`, producing a multi-architecture `.nupkg` (usable from a local folder feed) and standalone C/C++ SDK `.zip` archives with a relocatable `MistKitConfig.cmake`.

**Affected Files**
* `Scripts/package-windows-artifacts.ps1` *(new)*
* `Scripts/bundle-windows-runtime.py` *(new)*
* `cmake/MistKitConfig.cmake` *(new)*

**Implementation Tasks**
1. Write `Scripts/package-windows-artifacts.ps1`:
   * Compile `MistKitFFI` (`-c release`) for `x86_64-unknown-windows-msvc` (`win-x64`) and `aarch64-unknown-windows-msvc` (`win-arm64`) passing `-Xlinker /DEF:Sources\MistKitFFI\MistKitFFI.def`.
   * Verify via `dumpbin /EXPORTS` that `MistKitFFI.dll` exports `< 100` symbols and every exported symbol begins with `mk_`.
2. Write `Scripts/bundle-windows-runtime.py`:
   * Parse PE import tables (`dumpbin /DEPENDENTS` or `pefile`) recursively starting from `MistKitFFI.dll`.
   * Copy matching architecture Swift runtime DLLs (`swiftCore.dll`, `swift_Concurrency.dll`, `swiftCRT.dll`, `swiftWinSDK.dll`, `Foundation*.dll`, `dispatch.dll`, `BlocksRuntime.dll`, etc.) from the Swift toolchain `runtime-development\usr\bin` into `dotnet/runtimes/<rid>/native/`.
   * Fail if any non-OS DLL (outside Win32 system DLLs and `vcruntime140`/`msvcp140`/`ucrtbase`) is unresolved.
3. Package downloadable outputs into `dist/`:
   * `BrightDigit.MistKit.<ver>.nupkg` and `BrightDigit.MistKit.<ver>.snupkg` via `dotnet pack -c Release`.
   * `MistKitFFI-windows-x64-<ver>.zip` and `MistKitFFI-windows-arm64-<ver>.zip` containing `include/{mistkit_ffi.h,mistkit.hpp}`, `lib/MistKitFFI.lib`, `lib/cmake/MistKit/MistKitConfig.cmake`, and `bin/*.dll`.

**Acceptance Criteria**
- [ ] `BrightDigit.MistKit.<ver>.nupkg` contains both `runtimes/win-x64/native/` and `runtimes/win-arm64/native/` payloads plus `buildTransitive` MSBuild targets and C/C++ headers.
- [ ] Extracted `MistKitFFI-windows-x64-<ver>.zip` links and runs via `find_package(MistKit CONFIG REQUIRED)` in CMake on a machine with **Swift removed from `PATH`**.

---

### [MK-303] Add `native-artifacts.yml` PR smoke-test workflow & GitHub Release asset uploader

**Context & Motivation**
Developers and reviewers need downloadable artifacts on pull requests and official `v*` GitHub Releases, verified in clean "zero-Swift-installed" consumer environments before any file is published.

**Affected Files**
* `.github/workflows/native-artifacts.yml` *(new)*
* `.github/workflows/release.yml`

**Implementation Tasks**
1. Create `.github/workflows/native-artifacts.yml` triggered on PRs (affecting `Sources/**`, `Package.swift`, `android/**`, `dotnet/**`, `Scripts/**`), `workflow_dispatch`, and `push: tags: ['v*']`:
   * **`android-artifacts` (`ubuntu-24.04`):** Runs `Scripts/package-android-artifacts.sh`, unzips `mistkit-android-m2repo-<ver>.zip` into an isolated temp directory outside the repo, builds a clean Android consumer test APK against that offline repo, runs an emulator smoke test calling `CloudKitService`, and uploads `.aar` + `m2repo.zip` via `actions/upload-artifact`.
   * **`windows-artifacts` (`windows-2025`):** Runs `Scripts/package-windows-artifacts.ps1`, clears Swift from `PATH` in a fresh PowerShell step, runs `dotnet add package BrightDigit.MistKit --source ./dist` on a clean `net8.0` console app + CMake C++20 build against `MistKitFFI-windows-x64-<ver>.zip`, executes both binaries, and uploads `.nupkg`, `.snupkg`, and `.zip`s via `actions/upload-artifact`.
2. Add a `release-assets` job (gated on `startsWith(github.ref, 'refs/tags/v')`):
   * Consolidates all Phase 3A files, generates `SHA256SUMS.txt`, creates SLSA build provenance attestations (`actions/attest-build-provenance`), and uploads all files to the GitHub Release (`gh release upload "${GITHUB_REF_NAME}" dist/* --clobber`).

**Acceptance Criteria**
- [ ] Every qualifying PR produces downloadable `mistkit-android` (`.aar` + `m2repo.zip`) and `BrightDigit.MistKit` (`.nupkg` + Windows C/C++ `.zip`s) workflow artifacts.
- [ ] Smoke tests execute cleanly with the Swift toolchain completely stripped from `PATH`.
- [ ] Tagging a release (`v*`) automatically attaches all 6 binary archives + `SHA256SUMS.txt` + build provenance to the GitHub Release without requiring external registry secrets.