# [MK-201] Introduce `CMistKitFFI` and `MistKitFFI` dynamic C-ABI targets without `unsafeFlags`

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-201` |
| **Phase** | Phase 2 — Shared C-ABI Facade (`MistKitFFI`) & Native Language Bindings |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-102`](MK-102-preserve-redirect-url-web-auth.md), [`MK-103`](MK-103-asset-transport-and-android-ca.md) |
| **Unblocks** | [`MK-202`](MK-202-mistkit-android-kotlin-library.md), [`MK-203`](MK-203-brightdigit-mistkit-dotnet-cpp.md) |
| **Labels** | `ffi`, `architecture` |

---

## Context & Motivation

Both Android (Kotlin via JNI) and Windows (C# via `[LibraryImport]` P/Invoke and C++20 via RAII header) need a stable, Swift-ABI-independent boundary. Exporting mangled Swift symbols on Windows hits the PE/COFF 65,535 symbol export limit, and `@_cdecl` cannot directly decorate `async` or throwing Swift methods. Moreover, `check-unsafe-flags.yml` forbids `unsafeFlags` in `Package.swift`.

## Affected Files

- `Package.swift`
- `Sources/CMistKitFFI/include/mistkit_ffi.h` *(new)*
- `Sources/MistKitFFI/MistKitFFI.def` *(new — Windows module definition file)*
- `Sources/MistKitFFI/exports.map` *(new — ELF version script for Android)*
- `Sources/MistKitFFI/*.swift` *(new — handle table, JSON DTO marshaling, external transport & token callbacks)*
- `Tests/MistKitFFITests/**` *(new)*

## Implementation Tasks

1. Add `.library(name: "MistKitFFI", type: .dynamic, targets: ["MistKitFFI"])`, `CMistKitFFI`, `MistKitFFI`, and `MistKitFFITests` to `Package.swift` with zero `unsafeFlags`.
2. Define C99 ABI types in `Sources/CMistKitFFI/include/mistkit_ffi.h`:
   - `mk_buffer_t { const uint8_t* data; size_t len; }` and `mk_buffer_free(mk_buffer_t)` (ensuring allocations on Swift's CRT heap are always freed inside Swift).
   - `mk_service_handle_t` and `mk_task_handle_t` (`uint64_t` opaque IDs backed by a `Mutex`-protected handle registry).
   - `mk_http_transport_vtable_t` allowing host platforms (`OkHttp` on Android, `HttpClient` on .NET, or `NULL` for default `URLSessionTransport`) to execute OpenAPI and CDN asset HTTP requests natively.
   - `mk_token_rotation_fn` callback forwarding `AdaptiveTokenManager` `X-Apple-CloudKit-Web-Auth-Token` rotations to native OS secure storage.
   - `mk_completion_fn` async callback + `mk_task_cancel(mk_task_handle_t)` wired to Swift `Task.cancel()`.
3. Implement `@_cdecl` entry points covering service lifecycle, `mk_fetch_web_auth_signin_url`, record CRUD (`query`, `lookup`, `modify`), zone operations, change-tracking (`fetchDatabaseChanges`, `fetchRecordZoneChanges`), user discovery, subscriptions, and asset upload.
4. Author `MistKitFFI.def` (Windows) and `exports.map` (Android) restricting exported symbols strictly to `mk_*`.

## Acceptance Criteria

- [ ] `check-unsafe-flags.yml` and `./Scripts/lint.sh` pass cleanly.
- [ ] `MistKitFFITests` verifies service creation, mocked HTTP transport injection, JSON round-tripping of all 12 CloudKit `FieldValue` variants, structured error serialization (all 14 `CloudKitError` cases + ADP detection), token rotation callbacks, and mid-flight task cancellation on macOS, Linux, Windows, and Android.
- [ ] Exported symbol list contains only `mk_*` entry points.

## Related Issues & References

- Blocked by: [`MK-102`](MK-102-preserve-redirect-url-web-auth.md), [`MK-103`](MK-103-asset-transport-and-android-ca.md)
- Unblocks: [`MK-202`](MK-202-mistkit-android-kotlin-library.md), [`MK-203`](MK-203-brightdigit-mistkit-dotnet-cpp.md)
- Roadmap index: [`../README.md`](../README.md)
