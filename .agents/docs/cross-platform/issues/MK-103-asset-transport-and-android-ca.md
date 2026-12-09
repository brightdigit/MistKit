# [MK-103] Decouple CDN asset HTTP execution via `AssetTransport` & add Android CA store bootstrap

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-103` |
| **Phase** | Phase 1 — SwiftPM Runtime Parity, Core Fixes & Live CI Verification |
| **GitHub Action** | Create new issue *(coordinate with `#474`)* |
| **Blocked By** | None |
| **Unblocks** | [`MK-104`](MK-104-android-api-floor-and-live-e2e-ci.md), [`MK-201`](MK-201-mistkit-ffi-c-abi-targets.md) |
| **Labels** | `platform:android`, `library-api`, `enhancement` |

---

## Context & Motivation

1. `CloudKitService+AssetUpload.swift` bypasses `OpenAPIRuntime.ClientTransport` when uploading raw asset bytes to pre-signed CDN `uploadURL`s (so CloudKit auth headers/query tokens are not leaked to third-party CDN hosts). However, hardcoding `URLSession` prevents Android (`OkHttp`) and Windows (`HttpClient`) native consumers from routing CDN uploads through the host OS network stack.
2. On Android, `FoundationNetworking`'s `libcurl` expects a PEM file bundle (e.g., `/etc/ssl/certs/ca-certificates.crt`), whereas Android stores system roots as individual DER certificates under `/apex/com.android.conscrypt/cacerts` or `/system/etc/security/cacerts`. Pure-Swift Android CLI/SwiftPM targets fail TLS verification unless `SSL_CERT_FILE` is bootstrapped.

> **Design Note (`#474` coordination):** Open issue `#474` (*Stream large CloudKit assets instead of buffering whole-file Data*) targets the same CDN upload path. Design `AssetTransport` so a streaming upload method (e.g., `AsyncSequence` / file URL) can be introduced cleanly alongside or instead of whole-buffer `Data` without breaking `MistKitFFI` (`MK-201`).

## Affected Files

- `Sources/MistKit/CloudKitService/AssetTransport.swift` *(new)*
- `Sources/MistKit/CloudKitService/URLSessionAssetTransport.swift` *(new)*
- `Sources/MistKit/CloudKitService/CloudKitService.swift`
- `Sources/MistKit/CloudKitService/CloudKitService+AssetUpload.swift`
- `Sources/MistKit/Platform/AndroidCABootstrap.swift` *(new)*

## Implementation Tasks

1. Define `public protocol AssetTransport: Sendable` with `func upload(data: Data, to url: URL, contentType: String?) async throws -> (Data, HTTPResponse)` (evaluating compatibility with `#474` streaming assets).
2. Provide `URLSessionAssetTransport` gated by `#if !os(WASI)` as the default parameter in `CloudKitService` initializers so existing Swift callers experience zero source breakage.
3. Add `AndroidCABootstrap.configureSystemCAStoreIfNeeded(cacheDirectory: URL)` gated by `#if os(Android)` that concatenates readable DER/PEM certs from `/apex/com.android.conscrypt/cacerts` and `/system/etc/security/cacerts` into a cached `cacert.pem` and sets `SSL_CERT_FILE` if unset.
4. Add unit tests using a mock `AssetTransport` to test CDN 200/4xx/5xx responses without real sockets.

## Acceptance Criteria

- [ ] `CloudKitService` accepts a custom `any AssetTransport`, defaulting seamlessly to `URLSessionAssetTransport` on `!os(WASI)`.
- [ ] `AndroidCABootstrap` compiles cleanly under Android cross-compilation (`aarch64` and `x86_64`) without `unsafeFlags`.
- [ ] Unit tests cover CDN 200, 4xx, and 5xx handling via a mock `AssetTransport`.
- [ ] `./Scripts/lint.sh` and `check-unsafe-flags.yml` pass without warnings.

## Related Issues & References

- Related open issue: `#474` (streaming large CloudKit assets)
- Roadmap index: [`../README.md`](../README.md)
