# [MK-202] Build `mistkit-android` Kotlin library (JNI bridge, Coroutines/Flow, `OkHttp`, Keystore)

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-202` |
| **Phase** | Phase 2 — Shared C-ABI Facade (`MistKitFFI`) & Native Language Bindings |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-201`](MK-201-mistkit-ffi-c-abi-targets.md) |
| **Unblocks** | [`MK-301`](MK-301-android-aar-m2repo-packaging.md) |
| **Labels** | `platform:android`, `ffi`, `enhancement` |

---

## Context & Motivation

Android developers expect an idiomatic Kotlin-first library using `suspend` functions, `Flow<RecordInfo>`, `okhttp3.OkHttpClient` (honoring Android `network_security_config.xml`, system/enterprise CAs, and removing the need to bundle `libcurl.so` + `libFoundationNetworking.so`), Chrome Custom Tabs sign-in, and Jetpack DataStore + Android Keystore token storage.

## Affected Files

- `android/settings.gradle.kts`, `android/build.gradle.kts` *(new)*
- `android/mistkit-android/build.gradle.kts` *(new)*
- `android/mistkit-android/consumer-rules.pro` *(new)*
- `android/mistkit-android/src/main/cpp/mistkit_jni.c` *(new)*
- `android/mistkit-android/src/main/kotlin/com/brightdigit/mistkit/**` *(new)*
- `android/mistkit-android/src/test/**` and `src/androidTest/**` *(new)*

## Implementation Tasks

1. Write `mistkit_jni.c` (~300 lines C11) bridging `com.brightdigit.mistkit.internal.NativeBridge` `external` methods to `mistkit_ffi.h`, caching `JavaVM*` in `JNI_OnLoad` and dispatching async completions back to Kotlin `CancellableContinuation`.
2. Implement `OkHttpBridge` adapting `okhttp3.OkHttpClient` (`Call.enqueue` + cancellation) to `mk_http_transport_vtable_t`.
3. Implement Kotlin public API (`com.brightdigit.mistkit`):
   - `CloudKitService` (`AutoCloseable`) with `suspend` methods and `Flow` pagination helpers.
   - `kotlinx.serialization` models for `RecordInfo`, `ZoneInfo`, `FieldValue` (`sealed interface`), `QueryFilter`, and `AssetUploadReceipt`.
   - `sealed class CloudKitException : Exception()` mapping all `CloudKitError` cases, including `AuthenticationRequiredException(reason, redirectUri)` and `AccessDeniedException.isAdvancedDataProtectionDisabled`.
   - `KeystoreTokenStorage` (AES-256-GCM via Android Keystore + debounced DataStore persistence for rotated `ckWebAuthToken`s) and `MistKitWebAuth` (Chrome Custom Tabs launcher + deep-link callback parser).
4. Configure R8/ProGuard `consumer-rules.pro` preserving JNI callback entry points.

## Acceptance Criteria

- [ ] Kotlin unit tests and Android Emulator `connectedDebugAndroidTest` pass for JNI lifecycle, coroutine cancellation (`job.cancel()` cancels Swift `Task` and `OkHttp` call), `FieldValue` serialization, and token rotation persistence.
- [ ] `libFoundationNetworking.so` and `libcurl.so` are not required when `OkHttpBridge` is active.

## Related Issues & References

- Blocked by: [`MK-201`](MK-201-mistkit-ffi-c-abi-targets.md)
- Unblocks: [`MK-301`](MK-301-android-aar-m2repo-packaging.md)
- Roadmap index: [`../README.md`](../README.md)
