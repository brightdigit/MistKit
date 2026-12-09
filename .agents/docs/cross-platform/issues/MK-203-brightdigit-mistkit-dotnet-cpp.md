# [MK-203] Build `BrightDigit.MistKit` .NET 8+ library (`LibraryImport`, NativeAOT, DPAPI/PasswordVault, C++20 header)

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-203` |
| **Phase** | Phase 2 — Shared C-ABI Facade (`MistKitFFI`) & Native Language Bindings |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-101`](MK-101-split-mistkit-tests-windows-swift-62.md), [`MK-201`](MK-201-mistkit-ffi-c-abi-targets.md) |
| **Unblocks** | [`MK-302`](MK-302-windows-nupkg-cpp-sdk-packaging.md) |
| **Labels** | `platform:windows`, `ffi`, `enhancement` |

---

## Context & Motivation

Windows developers build across C# (.NET 8+, WinUI 3, WPF, ASP.NET Core, Console) and native C++20. Using `.NET 8` `[LibraryImport]` source generation + `System.Text.Json` `JsonSerializerContext` ensures full NativeAOT and trimming support, while a single header-only C++20 wrapper (`mistkit.hpp`) unlocks native Win32/C++ consumers over the exact same `MistKitFFI.dll`.

## Affected Files

- `dotnet/BrightDigit.MistKit.sln` *(new)*
- `dotnet/src/BrightDigit.MistKit/BrightDigit.MistKit.csproj` *(new)*
- `dotnet/src/BrightDigit.MistKit/**.cs` *(new)*
- `dotnet/src/BrightDigit.MistKit/buildTransitive/BrightDigit.MistKit.targets` *(new)*
- `dotnet/native/include/mistkit.hpp` *(new)*
- `dotnet/tests/BrightDigit.MistKit.Tests/**` *(new)*
- `cmake/tests/cpp_smoke_test.cpp` *(new)*

## Implementation Tasks

1. Implement `NativeMethods.cs` using `[LibraryImport("MistKitFFI", StringMarshalling = StringMarshalling.Utf8)]` and `SafeHandle` wrappers (`MistKitServiceSafeHandle`) guaranteeing deterministic `mk_service_destroy` and `mk_buffer_free` cleanup.
2. Implement `HttpClientTransportBridge` routing `mk_http_transport_vtable_t` through `System.Net.Http.HttpClient`.
3. Implement C# public surface (`BrightDigit.MistKit`):
   - `CloudKitService : IDisposable` with `Task<T>` async methods accepting `CancellationToken` (registering `token.Register(() => mk_task_cancel(handle))`) and `IAsyncEnumerable<RecordInfo>` paginators.
   - Immutable `record` DTOs (`RecordInfo`, `FieldValue` polymorphic hierarchy via `[JsonPolymorphic]`, `CloudKitException` hierarchy with `IsAdvancedDataProtectionBlocked`).
   - `DpapiTokenStorage` (`ProtectedData.Protect` for unpackaged .NET apps), `PasswordVaultTokenStorage` (for MSIX/WinUI 3), and `LoopbackWebAuthAuthenticator` (`127.0.0.1` ephemeral HTTP callback listener + system browser launch).
4. Write `mistkit.hpp` providing zero-dependency C++20 RAII wrappers (`mistkit::buffer`, `mistkit::service`, `std::future` / callback async invocations) over `mistkit_ffi.h`.
5. Add MSBuild `BrightDigit.MistKit.targets` so unpackaged WinUI 3 and native C++ MSBuild projects automatically copy `runtimes/win-$(Platform)/native/*.dll` to `$(TargetDir)`.

## Acceptance Criteria

- [ ] `dotnet test` passes all xUnit tests on Windows (`x64`, NativeAOT publish verification enabled via `<IsAotCompatible>true</IsAotCompatible>`).
- [ ] CMake C++20 smoke test compiles cleanly under MSVC (`/std:c++20 /W4 /WX`) and executes service creation, mock query, and clean destruction with zero leaks.

## Related Issues & References

- Blocked by: [`MK-101`](MK-101-split-mistkit-tests-windows-swift-62.md), [`MK-201`](MK-201-mistkit-ffi-c-abi-targets.md)
- Unblocks: [`MK-302`](MK-302-windows-nupkg-cpp-sdk-packaging.md)
- Roadmap index: [`../README.md`](../README.md)
