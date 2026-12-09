# [MK-101] Split `MistKitTests` to resolve Windows Swift 6.2 compiler emission abort

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-101` |
| **Phase** | Phase 1 — SwiftPM Runtime Parity, Core Fixes & Live CI Verification |
| **GitHub Action** | Update existing issue `#488` |
| **Blocked By** | None |
| **Unblocks** | [`MK-203`](MK-203-brightdigit-mistkit-dotnet-cpp.md) |
| **Labels** | `platform:windows`, `ci`, `testing` |

---

## Context & Motivation

In `.github/workflows/MistKit.yml`, `build-windows` (running on `windows-2022` — note `windows-2025` is currently blocked by MSVC STL 14.52 / Clang 22 in `swift-crypto`) currently drops Swift `6.2-RELEASE` from the matrix (tracked in `#488` and [`.agents/docs/research/windows-6.2-ci-failure-462.md`](../../research/windows-6.2-ci-failure-462.md)).

`MistKit` and `MistKitOpenAPI` compile cleanly on Windows Swift 6.2, but `MistKitTests` exceeds the Windows Swift 6.2 frontend IR/symbol emission ceiling and aborts silently with exit code `1` during module emission. Existing `#if !(os(Windows) && compiler(>=6.2) && compiler(<6.3))` body gates are no longer sufficient as the test target grows.

## Affected Files

- `Package.swift`
- `Tests/MistKitTests/**`
- `.github/workflows/MistKit.yml`

## Implementation Tasks

1. Extract shared test mocks, fixtures, and `Platform` helpers into an internal test-support target `Tests/MistKitTestSupport`.
2. Split `Tests/MistKitTests` into two balanced test targets (each `< 13,500` lines):
   - `Tests/MistKitCoreTests` (`Models/`, `Authentication/`, `OpenAPI/`, `FieldValue` conversions, `Extensions/`).
   - `Tests/MistKitServiceTests` (`CloudKitService/` operations, middleware integration, pagination, error mapping).
3. Remove all `#if !(os(Windows) && compiler(>=6.2) && compiler(<6.3))` conditional blocks and `.disabled(if: Platform.isWindowsSwift62)` annotations across `FieldValueConversionTests+Lists.swift`, `AuthenticationMiddlewareTests+TokenRotation.swift`, `RecordOperationConversionTests+EncryptedValidation`, and `LoggingMiddlewareTests+DebugBodyReplay`.
4. Restore `swift-6.2-release` (`6.2-RELEASE`) to the `build-windows` matrix in `.github/workflows/MistKit.yml` (without `continue-on-error`).
5. Update any CI scripts, Codecov flags, or test filters referencing `--filter MistKitTests` / target names.

## Acceptance Criteria

- [ ] `swift test` passes 100% of unit tests on `windows-2022` across Swift `6.1-RELEASE`, `6.2-RELEASE`, and `6.3-RELEASE` with zero skipped Swift 6.2 suites.
- [ ] `.github/workflows/MistKit.yml` runs Swift `6.2-RELEASE` in `build-windows` as a gating check (no `continue-on-error` workaround).
- [ ] `./Scripts/lint.sh` and `check-unsafe-flags.yml` pass without warnings.

## Related Issues & References

- Existing issue: `#488` (and prior investigation `#462`)
- Research: [`.agents/docs/research/windows-6.2-ci-failure-462.md`](../../research/windows-6.2-ci-failure-462.md)
- Memory: [`.agents/memory/reference_windows_62_mistkittests_emit_abort.md`](../../../memory/reference_windows_62_mistkittests_emit_abort.md)
- Roadmap index: [`../README.md`](../README.md)
