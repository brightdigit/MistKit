# [MK-402] Build `Examples/MistDemoWindows` reference app (WinUI 3 C# .NET 8 + C++20 CLI sample)

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-402` |
| **Phase** | Phase 4 — Sample Applications & Developer Documentation |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-302`](MK-302-windows-nupkg-cpp-sdk-packaging.md) |
| **Unblocks** | [`MK-403`](MK-403-multiplatform-developer-docs.md) |
| **Labels** | `platform:windows`, `examples` |

---

## Context & Motivation

Provides Windows desktop and native systems developers with working reference code for both managed C# (WinUI 3 / .NET 8) and unmanaged C++20 (`mistkit.hpp`).

## Affected Files

- `Examples/MistDemoWindows/MistDemoWinUI/**` *(new WinUI 3 / .NET 8 app)*
- `Examples/MistDemoWindows/MistDemoCppCli/**` *(new CMake C++20 CLI)*
- `.github/workflows/examples.yml`

## Implementation Tasks

1. Build `MistDemoWinUI` (WinUI 3 / Windows App SDK, .NET 8):
   - Uses `LoopbackWebAuthAuthenticator` (`http://127.0.0.1:<port>/callback`) + system browser launch to capture `ckWebAuthToken` and persist rotated tokens via `PasswordVaultTokenStorage` / `DpapiTokenStorage`.
   - Demonstrates `Note` listing, creation, modification, binary asset upload/download (preserving CloudKit's server-minted `fileChecksum` content address from `AssetUploadReceipt` — do **not** implement plaintext SHA-256 checksum comparison; see [`.agents/docs/research/asset-filechecksum.md`](../../research/asset-filechecksum.md)), `IAsyncEnumerable` zone change sync, `CancellationToken` cancellation, and ADP warning banners.
2. Build `MistDemoCppCli` (`CMakeLists.txt` + `main.cpp` using `mistkit.hpp`):
   - Demonstrates public database query and record lookup from pure C++20 linked against the Phase 3A `MistKitFFI-windows-x64` SDK package.
3. Add a `windows-2025` consumer build verification job to `.github/workflows/examples.yml` (consumes prebuilt Phase 3A `.nupkg` / C++ SDK `.zip`, requiring no Swift toolchain).

## Acceptance Criteria

- [ ] Both `MistDemoWinUI` (`dotnet build -c Release`) and `MistDemoCppCli` (`cmake --build`) compile cleanly on `windows-2025` in `.github/workflows/examples.yml`.
- [ ] Includes a self-contained `Examples/MistDemoWindows/README.md` covering CloudKit Console API Token callback setup and local artifact consumption.

## Related Issues & References

- Blocked by: [`MK-302`](MK-302-windows-nupkg-cpp-sdk-packaging.md)
- Unblocks: [`MK-403`](MK-403-multiplatform-developer-docs.md)
- Research: [`.agents/docs/research/asset-filechecksum.md`](../../research/asset-filechecksum.md)
- Roadmap index: [`../README.md`](../README.md)
