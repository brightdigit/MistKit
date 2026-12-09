# [MK-306] Create `vcpkg` port (`mistkit`) & automate release SHA-512 version-bump PRs

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-306` |
| **Phase** | Phase 3B — Automated Package Registry Publishing |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-303`](MK-303-native-artifacts-ci-and-release.md) |
| **Unblocks** | None |
| **Labels** | `platform:windows`, `release`, `packaging` |

---

## Context & Motivation

Native Windows C and C++20 developers predominantly consume third-party libraries via `vcpkg` (`vcpkg.json` manifest mode). Because Phase 3A already publishes prebuilt `MistKitFFI-windows-x64-<ver>.zip` and `MistKitFFI-windows-arm64-<ver>.zip` archives containing headers, `.lib` import libraries, Swift runtime `.dll`s, and `MistKitConfig.cmake`, a `vcpkg` binary-archive port lets C++ developers consume MistKit in seconds **without installing Swift on their build machines**.

## Affected Files

- `packaging/vcpkg/ports/mistkit/vcpkg.json` *(new)*
- `packaging/vcpkg/ports/mistkit/portfile.cmake` *(new)*
- `packaging/vcpkg/ports/mistkit/usage` *(new)*
- `Scripts/update-vcpkg-port.py` *(new)*
- `.github/workflows/publish-registries.yml`

## Implementation Tasks

1. Create the `mistkit` port template under `packaging/vcpkg/ports/mistkit/`:
   - Restrict `supports` expression in `vcpkg.json` to `"windows & (x64 | arm64) & !static & !uwp"`.
   - Author `portfile.cmake` using `vcpkg_check_linkage(ONLY_DYNAMIC_LIBRARY)` and `vcpkg_download_distfile` selecting the `x64` or `arm64` Phase 3A GitHub Release `.zip` with verified `SHA512`, installing headers to `${CURRENT_PACKAGES_DIR}/include`, `MistKitFFI.lib` to `lib/`, `.dll`s to `bin/` (plus debug symbol routing), `MistKitConfig.cmake` to `share/mistkit/`, and `LICENSE` to `share/mistkit/copyright`.
2. Write `Scripts/update-vcpkg-port.py` to compute SHA-512 hashes of the released `.zip` assets, stamp `<ver>` and hashes into `packaging/vcpkg/ports/mistkit/`, and archive `mistkit-vcpkg-overlay-<ver>.zip` (attached to the GitHub Release for immediate `--overlay-ports` use).
3. Add a `validate-and-pr-vcpkg` CI job on `windows-2025` (no Swift toolchain needed) that tests `vcpkg install mistkit:x64-windows --overlay-ports=packaging/vcpkg/ports` and opens an automated PR against `brightdigit/vcpkg-registry` (and optionally prepares the upstream `microsoft/vcpkg` PR branch).

## Acceptance Criteria

- [ ] `vcpkg install mistkit:x64-windows` and `mistkit:arm64-windows` succeed via `--overlay-ports` on a clean `windows-2025` runner with no Swift toolchain installed.
- [ ] Downstream CMake `find_package(MistKit CONFIG REQUIRED)` resolves `MistKit::MistKitFFI` and automatically deploys runtime DLLs via `vcpkg` applocal copy on build.

## Related Issues & References

- Blocked by: [`MK-303`](MK-303-native-artifacts-ci-and-release.md)
- Roadmap index: [`../README.md`](../README.md)
