# [MK-102] Preserve `redirectURL` in `ErrorResponse` & `CloudKitError.authenticationRequired`

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-102` |
| **Phase** | Phase 1 — SwiftPM Runtime Parity, Core Fixes & Live CI Verification |
| **GitHub Action** | **Already implemented in `v1.0.0-beta.6`** — verify & close `#489` |
| **Blocked By** | None |
| **Unblocks** | [`MK-201`](MK-201-mistkit-ffi-c-abi-targets.md) |
| **Labels** | `library-api`, `enhancement` |

---

## Status Note (`v1.0.0-beta.6`)

> **Implemented on `main` (`ee2ee83` / `v1.0.0-beta.6`):**
> - `openapi.yaml` includes `redirectURL` on `ErrorResponse` (and regenerated `Sources/MistKitOpenAPI/`).
> - `Sources/MistKit/CloudKitService/CloudKitError.swift` defines `case authenticationRequired(reason: String?, redirectURL: String? = nil)` and `CloudKitError+Retry.swift` exposes `public var redirectURL: String?`.
> - `Sources/MistKit/CloudKitService/CloudKitService+WebAuthSignIn.swift` implements `public func fetchWebAuthSignInURL() async throws(CloudKitError) -> URL` (calling `fetchCallerSignedWithAPIToken` and validating an `https` Apple sign-in URL).
>
> **Remaining action:** Verify `mistdemo` exercises `fetchWebAuthSignInURL()` end-to-end and close `#489`.

---

## Original Context & Motivation

Outside Apple platforms, `CKFetchWebAuthTokenOperation` is unavailable. Android and Windows clients must initiate CloudKit Web Services sign-in by calling a user-authenticated endpoint (`/users/caller`) with `ckAPIToken`, receiving HTTP `421 AUTHENTICATION_REQUIRED`, and opening the returned `redirectURL` in the user's browser.

## Affected Files (Shipped)

- `openapi.yaml`
- `Sources/MistKitOpenAPI/**` *(generated via `./Scripts/generate-openapi.sh`)*
- `Sources/MistKit/CloudKitService/CloudKitError.swift`
- `Sources/MistKit/CloudKitService/CloudKitError+OpenAPI.swift`
- `Sources/MistKit/CloudKitService/CloudKitError+Retry.swift`
- `Sources/MistKit/CloudKitService/CloudKitService+WebAuthSignIn.swift`

## Verification Checklist (Before Closing `#489`)

- [x] `openapi.yaml` defines `redirectURL` on `ErrorResponse` and `check-generated-openapi.yml` passes.
- [x] `CloudKitError.authenticationRequired` exposes `redirectURL` populated from HTTP `421` JSON payloads.
- [x] `CloudKitService.fetchWebAuthSignInURL()` returns the validated `https` Apple sign-in `URL` under unit tests.
- [ ] Confirm `mistdemo` sign-in flow exercises `fetchWebAuthSignInURL()` and close `#489`.

## Related Issues & References

- Existing issue: `#489`
- Roadmap index: [`../README.md`](../README.md)
