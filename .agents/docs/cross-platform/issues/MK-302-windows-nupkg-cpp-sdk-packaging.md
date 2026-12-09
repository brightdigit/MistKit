# [MK-302] Create Windows `.nupkg` and standalone C/C++ SDK `.zip` (`win-x64`, `win-arm64`) packaging scripts

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-302` |
| **Phase** | Phase 3A — Standalone Downloadable Artifacts & Local Drop-In Use |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-203`](MK-203-brightdigit-mistkit-dotnet-cpp.md) |
| **Unblocks** | [`MK-303`](MK-303-native-artifacts-ci-and-release.md), [`MK-402`](MK-402-example-mistdemo-windows.md) |
| **Labels** | `platform:windows`, `packaging`, `ci` |

---

## Context & Motivation

Target Windows end-user machines do not have the Swift toolchain installed. Packaging must bundle the exact matching Swift for Windows runtime DLLs alongside `MistKitFFI.dll` for both `x64` and `arm64`, producing a multi-architecture `.nupkg` (usable from a local folder feed) and standalone C/C++ SDK `.zip` archives with a relocatable `MistKitConfig.cmake`.

## Affected Files

- `Scripts/package-windows-artifacts.ps1` *(new)*
- `Scripts/bundle-windows-runtime.py` *(new)*
- `cmake/MistKitConfig.cmake` *(new)*

## Implementation Tasks

1. Write `Scripts/package-windows-artifacts.ps1`:
   - Compile `MistKitFFI` (`-c release`) for `x86_64-unknown-windows-msvc` (`win-x64`) and `aarch64-unknown-windows-msvc` (`win-arm64`), passing `-Xlinker /DEF:Sources\MistKitFFI\MistKitFFI.def`.
   - Verify via `dumpbin /EXPORTS` that `MistKitFFI.dll` exports `< 100` symbols and every exported symbol begins with `mk_`.
2. Write `Scripts/bundle-windows-runtime.py`:
   - Parse PE import tables (`dumpbin /DEPENDENTS` or `pefile`) recursively starting from `MistKitFFI.dll`.
   - Copy matching architecture Swift runtime DLLs (`swiftCore.dll`, `swift_Concurrency.dll`, `swiftCRT.dll`, `swiftWinSDK.dll`, `Foundation*.dll`, `dispatch.dll`, `BlocksRuntime.dll`, etc.) from the Swift toolchain `runtime-development\usr\bin` into `dotnet/runtimes/<rid>/native/`.
   - Fail if any non-OS DLL (outside Win32 system DLLs and `vcruntime140`/`msvcp140`/`ucrtbase`) is unresolved.
3. Package downloadable outputs into `dist/`:
   - `BrightDigit.MistKit.<ver>.nupkg` and `BrightDigit.MistKit.<ver>.snupkg` via `dotnet pack -c Release`.
   - `MistKitFFI-windows-x64-<ver>.zip` and `MistKitFFI-windows-arm64-<ver>.zip` containing `include/{mistkit_ffi.h,mistkit.hpp}`, `lib/MistKitFFI.lib`, `lib/cmake/MistKit/MistKitConfig.cmake`, and `bin/*.dll`.

## Acceptance Criteria

- [ ] `BrightDigit.MistKit.<ver>.nupkg` contains both `runtimes/win-x64/native/` and `runtimes/win-arm64/native/` payloads plus `buildTransitive` MSBuild targets and C/C++ headers.
- [ ] Extracted `MistKitFFI-windows-x64-<ver>.zip` links and runs via `find_package(MistKit CONFIG REQUIRED)` in CMake on a machine with **Swift removed from `PATH`**.

## Related Issues & References

- Blocked by: [`MK-203`](MK-203-brightdigit-mistkit-dotnet-cpp.md)
- Unblocks: [`MK-303`](MK-303-native-artifacts-ci-and-release.md), [`MK-402`](MK-402-example-mistdemo-windows.md)
- Roadmap index: [`../README.md`](../README.md)
