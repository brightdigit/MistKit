# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

MistKit is a Swift Package for Server-Side and Command-Line Access to CloudKit Web Services. It targets cross-platform Swift (including Linux, WASI, and Windows) using modern Swift concurrency and code generated from Apple's CloudKit Web Services OpenAPI specification.

## Key Project Context

- **Purpose**: Provides a Swift interface to CloudKit Web Services (REST API) rather than the CloudKit framework
- **Target Platforms**: Cross-platform including macOS, iOS, tvOS, watchOS, visionOS, Linux, WASI, and Windows
- **Default Branch**: `main`
- **API Reference**: The `openapi.yaml` file contains the OpenAPI 3.0.3 specification for Apple's CloudKit Web Services
- **Code Generation**: Generated client code lives in `Sources/MistKitOpenAPI/` and `Sources/MistKitManagementOpenAPI/` (each its own target/product) and is committed
- **Targets/products**: `MistKit` (curated wrapper), `MistKitOpenAPI` (raw generated CloudKit Web Services client + types, `public`) and `MistKitManagementOpenAPI` (raw generated CloudKit Management API client from `management-openapi.yaml`, `public`). `import MistKit` for the curated API; add `import MistKitOpenAPI` / `import MistKitManagementOpenAPI` only to reach raw generated types

## Development Commands

### Swift Package Commands
```bash
# Build the package
swift build

# Run tests
swift test

# Run tests with coverage
swift test --enable-code-coverage

# Build for release
swift build -c release

# Clean build artifacts
swift package clean

# Update dependencies
swift package update

# Resolve package dependencies
swift package resolve

# Generate Xcode project (if needed)
swift package generate-xcodeproj
```

### OpenAPI Code Generation
```bash
# Generate OpenAPI client code (run this after modifying openapi.yaml or
# management-openapi.yaml; it regenerates both targets)
./Scripts/generate-openapi.sh

# Or manually with swift-openapi-generator
swift run swift-openapi-generator generate \
    --output-directory Sources/MistKitOpenAPI \
    --config openapi-generator-config.yaml \
    openapi.yaml
```

### Development Workflow
```bash
# Run specific test
swift test --filter TestClassName.testMethodName

# Run tests in parallel
swift test --parallel

# Show test output
swift test --verbose

# Format + lint
# swift-format, swiftlint, periphery, and swift-openapi-generator are pinned
# in mise.toml — do NOT invoke them from PATH directly. Run them THROUGH mise:
mise exec -- swift-format -i -r Sources/ Tests/
mise exec -- swiftlint              # lint
mise exec -- swiftlint --fix        # auto-fix

# Or run the full lint pipeline (build + swiftlint + header.sh + periphery):
./Scripts/lint.sh
```

### MistDemo Commands
```bash
# MistDemo is located in Examples/MistDemo and must be run from there
cd Examples/MistDemo

# Build MistDemo
swift build

# Run MistDemo commands
swift run mistdemo --help
swift run mistdemo auth-token
swift run mistdemo auth-tokens
swift run mistdemo current-user
swift run mistdemo query
swift run mistdemo lookup
swift run mistdemo create
swift run mistdemo update
swift run mistdemo modify
swift run mistdemo delete
swift run mistdemo upload-asset
swift run mistdemo lookup-zones
swift run mistdemo fetch-changes
swift run mistdemo demo-in-filter
swift run mistdemo demo-errors
swift run mistdemo test-public
swift run mistdemo test-private
swift run mistdemo probe-encrypted   # issue #392: encrypted-field probe for one web-auth user
swift run mistdemo export-schema [--raw] [--environment production]  # Management API (needs CLOUDKIT_MANAGEMENT_TOKEN + DEVELOPMENT_TEAM)

# Configuration (no config-file flag — MistDemo uses Swift Configuration):
# highest priority first — (1) CLI args, (2) CLOUDKIT_-prefixed env vars,
# (3) a .env file in the working dir (Examples/MistDemo/.env, CLOUDKIT_-prefixed),
# (4) in-memory defaults. Provide credentials via env vars or .env, e.g.:
#   CLOUDKIT_CONTAINER_ID=iCloud.com.yourorg.yourapp
#   CLOUDKIT_ENVIRONMENT=development
#   CLOUDKIT_API_TOKEN=…  CLOUDKIT_WEB_AUTH_TOKEN=…           # web-auth scopes
#   CLOUDKIT_SHAREE_WEB_AUTH_TOKEN=…  CLOUDKIT_SHAREE_EMAIL=… # test-private share
#   CLOUDKIT_KEY_ID=…     CLOUDKIT_PRIVATE_KEY[_PATH]=…       # server-to-server
# Recognized keys: CLOUDKIT_CONTAINER_ID, CLOUDKIT_DATABASE, CLOUDKIT_ENVIRONMENT,
# CLOUDKIT_API_TOKEN, CLOUDKIT_WEB_AUTH_TOKEN, CLOUDKIT_SHAREE_WEB_AUTH_TOKEN,
# CLOUDKIT_SHAREE_EMAIL, CLOUDKIT_KEY_ID, CLOUDKIT_PRIVATE_KEY,
# CLOUDKIT_PRIVATE_KEY_PATH, CLOUDKIT_LOOKUP_EMAIL, CLOUDKIT_ERROR,
# CLOUDKIT_MANAGEMENT_TOKEN and DEVELOPMENT_TEAM (unprefixed; shared with
# Xcode signing) for export-schema.
# Capture sharer+sharee tokens: swift run mistdemo auth-tokens --sharee-email …
#   (add --output env for KEY=value-only stdout)
# Refresh the MistDemo Integration CI secrets after a 421 AUTHENTICATION_REQUIRED
# (from repo root): ./Scripts/refresh-web-auth-tokens.sh [--update-env] [--rerun]
swift run mistdemo query
```

## Architecture Considerations

### FieldValue Type Architecture

MistKit uses separate types for requests and responses at the OpenAPI schema level to accurately model CloudKit's asymmetric API behavior:

**Type Layers:**
1. **Domain Layer**: `FieldValue` enum — each kind carries `Arity<T>` (`.value` / `.list`), so lists are homogeneous by construction and nesting is unrepresentable (`Sources/MistKit/Models/FieldValues/FieldValue.swift`). There is no `case list([FieldValue])` (issue #481).
2. **API Request Layer**: `FieldValueRequest` - Optional type field; CloudKit infers type from value structure, except for ambiguous scalars (see below) and list values / IN/NOT_IN filters, which are tagged with the granular `*_LIST` family
3. **API Response Layer**: `FieldValueResponse` - Optional type field; list responses use `STRING_LIST` / `INT64_LIST` / … (not a flat `LIST` tag — verified live 2026-09-09)

**Homogeneous lists (issue #481):** Write `.string(.list(["a","b"]))` or `.string(.list([]))` — empty lists keep their element type. Deprecated scalar factories (`FieldValue.string(_: String)`, etc.) forward to `.value` for migration; there is no polyfill for the old heterogeneous `.list([FieldValue])`. Accessors: `stringValue` unwraps `.value` only; `stringListValue` unwraps `.list`; deprecated `listValue` flattens to `[FieldValue]` of `.value`s.

**`FieldValue`'s own `Codable` is strict:** it encodes and decodes only `{"value": …, "type": …}`, the `WireFieldValue` `.always` shape, by delegating to `WireFieldValue` (`FieldValue+Codable.swift`). Untagged input and `{"value": null}` are decoding errors, so every kind round-trips (TIMESTAMP, BYTES, whole-valued DOUBLE, empty lists). CloudKit request/response conversion does not use it: requests go through `FieldValueRequest`, responses through `FieldValueResponse`.

**Request type tagging (issue #375 / #481):** Most scalar request values omit `type` and let CloudKit infer it from the value structure. Three scalar types are ambiguous on the wire and **must** carry an explicit `type`, otherwise CloudKit infers the wrong type and rejects the write with `BAD_REQUEST`:
- `TIMESTAMP` (`.date(.value)`) — a millisecond number, otherwise read as `INT64`/`DOUBLE`
- `BYTES` (`.bytes(.value)`) — domain `Data`, encoded as a base64 string on the wire, otherwise read as `STRING`
- `DOUBLE` (`.double(.value)`) — a whole-valued double serializes without a fraction, otherwise read as `INT64`

**Encrypted fields must also be tagged (issue #392).** A field named in `RecordOperation.encryptedFields` is sent with `isEncrypted: true`, and CloudKit will not infer the type of an encrypted value. Verified live on 2026-09-14 (`iCloud.com.brightdigit.MistDemo`/development/private, web-auth): `{"value":"…","isEncrypted":true}` with no `type` is rejected with `BAD_REQUEST "invalid attempt to set value type ENCRYPTED_BYTES for field 'secret' for type 'Note', defined to be: ENCRYPTED_STRING"`, while `{"value":"…","type":"STRING","isEncrypted":true}` succeeds and CloudKit echoes `"type":"STRING","isEncrypted":true` with the plaintext value on the modify response, `records/lookup` and `records/query`. Since #481 every list arity already carries its `*_LIST` tag and `.double`/`.bytes`/`.date` scalars carry theirs, so `Components.Schemas.RecordOperation.explicitType(for:)` only has to supply `STRING`, `INT64` and `LOCATION` for untagged `.value` scalars — it fills in `_type` only when the request conversion left it `nil`. Use `swift run mistdemo probe-encrypted` (Examples/MistDemo) to re-verify against a live account.

Object-shaped values (`REFERENCE`, `ASSET`, `LOCATION`) and scalar `STRING`/`INT64` stay untagged. **List arities always tag** `STRING_LIST` / `INT64_LIST` / … (including record-field writes, not only IN/NOT_IN). Tagging happens in the exhaustive `init(from:)` switch (`Components.Schemas.FieldValueRequest.swift`). `type` is *not* required globally because CloudKit documents it as optional.

**Timestamps must be whole milliseconds.** CloudKit rejects a fractional `TIMESTAMP` (e.g. `1747999812347.89`) with `BAD_REQUEST "Invalid value, expected type TIMESTAMP"`, and Swift's `Date` carries sub-millisecond precision — so `.date` values (scalar and list elements) are `.rounded()` on the way out, not just tagged. **The same constraint applies to `LocationValue.timestamp`**, which is a second, nested millisecond field with no `type` tag of its own to disambiguate it; that instance was found only via a live CelestraCloud integration failure (PR #377, commit `1eb639a`). Sub-millisecond precision is therefore destroyed on every write: a `Date` in is a different `Date` out.

**Response type recovery (issue #375):** The generated `value` `oneOf` is *undiscriminated* — the decoder tries cases first-match-wins (`String → Int64 → Double → Bytes → Date`), so a whole-millisecond `TIMESTAMP` decodes as `Int64Value` and a base64 `BYTES` string decodes as `StringValue`. The response conversion therefore honors an explicit `type` *over* the decoded case (`makeTypedScalar` in `FieldValue+Components+Scalar.swift`). For the genuinely-ambiguous scalars whose correct interpretation differs from inference it produces the typed value directly: `TIMESTAMP`/`DOUBLE` from any numeric case, `BYTES` from any string case (decoded with `Data(base64Encoded:)`; malformed tagged base64 throws `ConversionError.typeValueMismatch` with the unwrapped string). `INT64`/`STRING` validate the category then defer to inference (which already yields them, and for `INT64` avoids truncating a fractional number). When `type` is absent it falls back to first-match-wins inference (`makeInferredScalar`), which is lossy for the ambiguous scalars (BYTES→`.string`, whole-number TIMESTAMP→`.int64`). Do **not** infer `.bytes` from untagged base64 — ordinary strings such as `"Chen"` decode as valid base64. Domain `.bytes` is `Data`; `bytesValue` re-encodes to base64 and `dataValue` matches `.bytes` only (no `.string` fallback). The generated `BytesValue` in `Sources/MistKitOpenAPI/` stays `String`.

When a scalar `type` *contradicts* the value's category — a numeric type (`TIMESTAMP`/`DOUBLE`/`INT64`) over a non-number, or a string type (`STRING`/`BYTES`) over a non-string — the response is internally inconsistent and the conversion **throws** `ConversionError.typeValueMismatch` (via `requireNumeric`/`requireString`) rather than coercing to the value's shape. This matches the codebase's existing fail-loud `unmappableFieldValue` philosophy.

**Complex/list contradiction validation (issues #376 / #481):** the same fail-loud check extends to complex and list response `type` tags. A declared `REFERENCE`/`ASSET`/`ASSETID`/`LOCATION` whose decoded value isn't the matching `oneOf` case **throws** `ConversionError.typeValueMismatch`. Granular list tags (`STRING_LIST`, …) require a `ListValue` container and decode to the matching `.kind(.list(...))`; a list tag over a non-list value throws. Untagged list responses infer a homogeneous element kind from the elements (or stay unrecoverable only when empty and untagged — live CloudKit still sends `STRING_LIST` for empty lists). `ASSETID` shares `AssetValue` with `ASSET`.

**Why Separate Request/Response Types?**
- CloudKit API has asymmetric behavior: requests tag type only when ambiguous, responses may always include it
- OpenAPI schema accurately models this asymmetry (openapi.yaml:867-920)
- Swift code generation produces type-safe request/response types
- Compiler prevents accidentally using response types in requests
- Cleaner architecture without nil type values in conversion code

**Generated Types:**
- `Components.Schemas.FieldValueRequest` - Used for modify, create, filter operations
- `Components.Schemas.FieldValueResponse` - Used for query, lookup, changes responses
- `Components.Schemas.RecordRequest` - Records in request bodies
- `Components.Schemas.RecordResponse` - Records in response bodies

**Conversion:**
- Request conversion: `Sources/MistKit/OpenAPI/Components/Components.Schemas.FieldValueRequest.swift` converts domain `FieldValue` → `FieldValueRequest`
- Response conversion: `Sources/MistKit/Models/FieldValues/FieldValue+Components.swift` (entry point + complex types) and `FieldValue+Components+Scalar.swift` (scalar type recovery) convert `FieldValueResponse` → domain `FieldValue`

### Modern Swift Features to Utilize
- Swift Concurrency (async/await) for all network operations
- Structured concurrency with TaskGroup for parallel operations
- Actors for thread-safe state management
- Result builders for query construction
- Property wrappers for CloudKit field mapping

### Package Structure
```
MistKit/
├── Sources/
│   ├── MistKit/           # Curated wrapper (CloudKitService, domain types, auth)
│   ├── MistKitOpenAPI/    # Generated CloudKit Web Services client + types (public, committed)
│   └── MistKitManagementOpenAPI/ # Generated Management API client (from management-openapi.yaml)
├── Tests/
│   └── MistKitTests/
├── Scripts/
│   ├── generate-openapi.sh # Generates both OpenAPI targets
│   └── refresh-web-auth-tokens.sh # Recapture MistDemo web-auth tokens → GitHub secrets
├── openapi.yaml           # CloudKit Web Services OpenAPI specification
├── management-openapi.yaml # CloudKit Management API OpenAPI specification
└── openapi-generator-config.yaml # Configuration for code generation
```

### CloudKitService Operations

`CloudKitService` operations are split across focused extension files (all paths relative to `Sources/MistKit/CloudKitService/`):

| File | Operations |
|------|-----------|
| `CloudKitService+Initialization.swift` | initializer overloads (API token, web auth token, server-to-server) |
| `CloudKitService+Operations.swift` | `queryRecords`, `queryAllRecords`, `lookupRecords` |
| `CloudKitService+WriteOperations.swift` | `modifyRecords`, `createRecord`, `updateRecord`, `deleteRecord` |
| `CloudKitService+ZoneOperations.swift` | `listZones`, `lookupZones(zoneIDs:)`, `fetchZoneChanges(syncToken:)` *(deprecated — see `CloudKitService+DatabaseChanges.swift`)* |
| `CloudKitService+DatabaseChanges.swift` | `fetchDatabaseChanges(syncToken:resultsLimit:)`, `fetchAllDatabaseChanges(...)` — `changes/database` |
| `CloudKitService+RecordZoneChanges.swift` | `fetchRecordZoneChanges(zones:...)` — `changes/zone` |
| `CloudKitService+RecordZoneChangesPagination.swift` | `fetchAllRecordZoneChanges(zones:...)` — per-zone auto-pagination |
| `CloudKitService+ModifyZones.swift` | `modifyZones(_:database:)` → `[ZoneChangeResult]`, `createZone(...)`, `deleteZone(...)` |
| `CloudKitService+SyncOperations.swift` | `fetchRecordChanges(zoneID:syncToken:resultsLimit:desiredKeys:desiredRecordTypes:database:)`, `fetchAllRecordChanges(zoneID:syncToken:resultsLimit:desiredKeys:desiredRecordTypes:maxPages:database:)` |
| `CloudKitService+UserOperations.swift` | `fetchCaller()`, `discoverUserIdentities(lookupInfos:)` *(there is no no-argument address-book form: GET `users/discover` returns HTTP 500, #28, so it is not wrapped)*, `lookupUsersByEmail(_:)`, `lookupUsersByRecordName(_:)` |
| `CloudKitService+LookupAllRecords.swift` | `lookupAllRecords(recordNames:desiredKeys:zoneID:database:batchSize:)` — auto-chunking convenience over `lookupRecords` |
| `CloudKitService+UserIdentityChunking.swift` | `discoverAllUserIdentities(lookupInfos:batchSize:)` — auto-chunking convenience over `discoverUserIdentities` |
| `CloudKitService+BatchChunking.swift` | internal `chunkedBatches` helper backing the auto-chunking conveniences |
| `CloudKitService+QueryPages.swift` | `queryRecordPages(_:limit:desiredKeys:continuationMarker:zoneID:database:)` — `AsyncThrowingStream` of query pages, with the stuck-marker guard |
| `CloudKitService+ModifyAllRecords.swift` | `modifyAllRecords(_:atomicZones:database:batchSize:)` — groups `ZonedRecordOperation`s by zone, chunks at `maxRecordsPerRequest`, `atomic` per zone |
| `CloudKitService+WebAuthSignIn.swift` | `fetchWebAuthSignInURL()` — the `redirectURL` of an API-token-only `users/caller` (`AUTHENTICATION_REQUIRED`) |
| `CloudKitService+ShareOperations.swift` | `resolveShares(_:)`, `acceptShares(_:)` *(public DB + web-auth, fixed — no `database:` parameter)* |
| `CloudKitService+CreateShare.swift` | `createShare(...)` *(private custom zone + web-auth; returns ``CreatedShare``)* |
| `CloudKitService+AssetOperations.swift` | `uploadAssets`, `requestAssetUploadURL` |
| `CloudKitService+AssetUpload.swift` | `uploadAssetData` |
| `CloudKitService+RecordManaging.swift` | record-managing convenience surface |
| `CloudKitService+Classification.swift` | operation classification (batch sync result tracking) |
| `CloudKitService+ErrorHandling.swift` | error mapping helpers |

**Zone selection on queries (issue #146):** `queryRecords` previously hard-coded `zoneID: .init(zoneName: "_defaultZone")` into the `records/query` body, making custom and shared zones unqueryable. The query path now takes an optional `zoneID: ZoneID? = nil`, threaded through the `Query` primitive, `queryAllRecords` (forwarded on every page), and `fetchExistingRecordNames`. This mirrors the existing `modifyRecords(_:atomic:zoneID:…)` parameter, and uses `ZoneID` rather than a bare `zoneName` string so shared zones can carry `ownerName`.

`nil` means **omit the `zoneID` key entirely** and let CloudKit resolve the database's default zone — it is not a silent policy default in the sense of `.agents/memory/feedback_no_silent_policy_defaults.md` (no credential or attribution semantics ride on it), and it matches the `zoneID`/`desiredKeys`/`numbersAsStrings` request-option convention already used by `modifyRecords`. The `database:` parameter deliberately still has **no** default.

`RecordManaging` declares only `queryAllRecords(recordType:)` (`Sources/MistKit/RecordManagement/RecordManaging.swift`) and stays zone-unaware — callers needing a specific zone should call `CloudKitService` directly.

**Sync/Change Operations:**
- `fetchRecordChanges(zoneID:syncToken:…:database:)` → `/records/changes` — returns `RecordChangesResult` with `records`, `syncToken`, `moreComing`. Filter by type with `desiredRecordTypes:`; there is no `recordType:` parameter.
- `fetchAllRecordChanges(zoneID:syncToken:…:maxPages:database:)` — auto-paginates using `moreComing` (with a `maxPages` ceiling) and returns a `(records:, syncToken:)` tuple
- `fetchZoneChanges(syncToken:)` → `/zones/changes` — returns `ZoneChangesResult`. **Deprecated** (`@available(*, deprecated)`): Apple deprecated `zones/changes` in favor of `changes/database`. Same for `fetchAllZoneChanges`.

  **Wire key is `metaSyncToken`, not `syncToken` (issue #430).** Verified against a live container (`iCloud.com.brightdigit.MistDemo`/`development`/private, web-auth): the response's top-level keys are exactly `[moreComing, metaSyncToken, zones]`, and a request sending `syncToken` is *silently ignored* — CloudKit replays page one instead of advancing, so `fetchZoneChanges`/`fetchAllZoneChanges` pagination never actually worked. Only `zones/changes` is affected; `changes/database`, `changes/zone` and `records/changes` all genuinely use `syncToken` — **do not rename those**. The rename is confined to `openapi.yaml`; every Swift-facing name (`ZoneChangesResult.syncToken`, its `init(syncToken:)` label, the `fetchZoneChanges(syncToken:)`/`fetchAllZoneChanges(syncToken:)` argument labels) is deliberately unchanged, so this is not source-breaking — `MistKitOpenAPI` is an `internal import`. `Tests/.../FetchZoneChanges/CloudKitServiceTests.FetchZoneChanges+WireFormat.swift` pins the sent and read keys.
- `fetchDatabaseChanges(syncToken:resultsLimit:)` → `/changes/database` — returns `DatabaseChangesResult` (*which zones* changed). Replacement for `fetchZoneChanges`. `fetchAllDatabaseChanges(...)` auto-paginates with `maxPages` + stuck-token detection.
- `fetchRecordZoneChanges(zones:...)` → `/changes/zone` — returns `RecordZoneChangesResult` (records *within* zones). Each zone carries its **own** `syncToken`/`moreComing`, so `fetchAllRecordZoneChanges(...)` re-requests only the zones still reporting `moreComing` and merges each zone's records across rounds (`ZoneChangesAccumulator`).
- `lookupZones(zoneIDs:)` → `/zones/lookup` — returns `[ZoneInfo]`
- `discoverUserIdentities(lookupInfos:)` → POST `/users/discover` — takes `[UserIdentityLookupInfo]`, returns `[UserIdentity]`

**User-Identity Operations (public DB + web-auth required):**
- `fetchCaller()` → `/users/caller` — returns `UserInfo`. Replaces Apple's deprecated `users/current` endpoint (the `fetchCurrentUser()` wrapper was removed in #421). Only valid against the public database with web-auth credentials.
- There is no wrapper for GET `/users/discover` (the address-book form): Apple returns HTTP 500 (#28). Use POST via `discoverUserIdentities(lookupInfos:)` / `discoverAllUserIdentities(lookupInfos:batchSize:)`.
- `lookupUsersByEmail(_:)` → POST `/users/lookup/email` — returns `[UserIdentity]`.
- `lookupUsersByRecordName(_:)` → POST `/users/lookup/id` — returns `[UserIdentity]`.

**Share Operations (issues #41 / #42 / #437 — create needs private custom zone + web-auth; resolve/accept are public DB + web-auth):**
- `createShare(...)` → `records/modify` — creates a root (`createShortGUID`) plus `cloudkit.share`, returns ``CreatedShare`` (`shortGUID`, share URL, ``ShareInfo``, root ``RecordInfo``).
- `resolveShares(_:)` → POST `/records/resolve` — resolves `[ShortGUIDDictionary]` into `[ShareRecordInfo]` (root record, `cloudkit.share` record, owner identity, the caller's participation).
- `acceptShares(_:)` → POST `/records/accept` — accepts `[ShortGUIDDictionary]` on behalf of the current user; returns the same `[ShareRecordInfo]` shape reporting the caller's resulting participation.

`createShare` writes against the caller's `database:` (typically `.private`) in a custom `zoneID`. Resolve/accept are documented **only** in Apple's archived CloudKit Web Services Reference (`FetchingRecordInformation` / `AcceptingShareRecords`), which fixes the path's database scope to `public`; they act on behalf of the *current* user, so — like `fetchCaller()` — they hard-code `.public(.requires(.webAuth))` and expose **no** `database:` parameter. Both validate the request as a whole: a bad short GUID fails the entire call rather than producing a per-item failure, so there is no `RecordResult`-style failure variant.

Set `ShortGUIDDictionary.shouldFetchRootRecord` to have CloudKit include the shared root record, optionally narrowed by `rootRecordDesiredKeys`. When CloudKit cannot match the caller to exactly one invited participant, `ShareRecordInfo.potentialMatchList` is non-empty and the user must choose which invitation they are claiming. Domain models live in `Sources/MistKit/Models/Sharing/`. The opaque token string is `ShortGUID`; the resolve/accept dictionary shape is `ShortGUIDDictionary`.

**Batch chunking (issue #307):** the two non-deprecated operations capped at CloudKit's 200-item-per-request limit (`CloudKitService.maxRecordsPerRequest`) each pair a single-request primitive with an auto-chunking convenience that splits the input into ≤`batchSize` batches, calls the primitive per batch, and concatenates results in input order. This mirrors the `queryRecords`/`queryAllRecords` page-primitive + auto-paginating-extension pattern. Because chunk count is `ceil(input.count / batchSize)` — deterministic and finite — there is **no** `maxPages`-style throwing ceiling; `batchSize` (default `maxRecordsPerRequest`, clamped to `1...maxRecordsPerRequest`) is the only knob. The shared engine is `chunkedBatches` (`CloudKitService+BatchChunking.swift`).

| Primitive (single request) | Auto-chunking convenience |
|----------------------------|---------------------------|
| `lookupRecords(recordNames:desiredKeys:zoneID:database:)` | `lookupAllRecords(recordNames:desiredKeys:zoneID:database:batchSize:)` |
| `discoverUserIdentities(lookupInfos:)` | `discoverAllUserIdentities(lookupInfos:batchSize:)` |

The `users/lookup/email` and `users/lookup/id` primitives (`lookupUsersByEmail` / `lookupUsersByRecordName`) are **deprecated by Apple** in favor of POST `users/discover` (verified against Apple's archived CloudKit Web Services reference), so they intentionally get **no** chunking convenience — callers needing >200 should use `discoverAllUserIdentities(lookupInfos:)`. `users/lookup/contacts` is likewise deprecated and unwrapped.

`listZones` is **not** a pagination candidate — `zones/list` (GET) returns every zone in one response with no continuation marker. `modifyRecords`/`sync<T>` already chunk by 200 internally. The `fetchAllRecordChanges` / `fetchAllZoneChanges` paginators already implement the page-primitive pattern with `maxPages` + stuck-token detection.

In MistDemo, integration runs targeting these endpoints use `PhaseContext.userContextService` (a public+web-auth `CloudKitService`) which is built from `CLOUDKIT_API_TOKEN` + `CLOUDKIT_WEB_AUTH_TOKEN` regardless of the primary `--database` selection. The `DatabaseConfiguration` / `AuthenticationCredentials` types in `Examples/MistDemo/Sources/MistDemoKit/Configuration/` enforce valid database+auth combinations at construction time.

**Result Types (Sources/MistKit/Models/ and Sources/MistKit/Models/Zones/):**
- `QueryResult` — `records: [RecordInfo]`, `continuationMarker: String?`
- `RecordChangesResult` — `records: [RecordInfo]`, `syncToken: String?`, `moreComing: Bool`
- `ZoneChangesResult` — `zones: [ZoneInfo]`, `syncToken: String?`, `moreComing: Bool` *(deprecated `zones/changes`; `syncToken` rides the wire as `metaSyncToken` — see #430 above)*
- `ZoneInfo` — `zoneName: String`, `ownerRecordName: String?`, `capabilities: [String]`, `syncToken: String?`, `atomic: Bool?`
- `ZoneChangeResult` — `OperationResult<ZoneInfo, ZoneTarget>`; the element type of `modifyZones` and of `DatabaseChangesResult.zones`
- `DatabaseChangesResult` — `zones: [ZoneChangeResult]`, `syncToken: String?`, `moreComing: Bool`, plus `changedZones`/`failures` conveniences
- `RecordZoneChangesResult` — `zones: [ZoneRecordChangesResult]`, plus `changes`/`failures`/`moreComing` conveniences (no top-level sync token — `changes/zone` paginates per zone)
- `ZoneRecordChanges` — one zone's `records: [RecordInfo]` + that zone's own `syncToken`/`moreComing`
- `ZoneChangesRequest` — a per-zone entry in a `changes/zone` request (`zoneID` + optional per-zone overrides)

**Per-zone failures (RecordResult pattern):** `changes/database`, `changes/zone` and `zones/modify` return an entry per zone that is *either* a success payload or a zone fetch error, modeled in `openapi.yaml` as `oneOf: [ZoneFetchFailure, <Success>]` (**failure variant first** — every `oneOf` in the spec lists it first, and `ZoneFetchFailure` requires `serverErrorCode`, so a success payload falls through to the success variant). These surface as `OperationResult<_, ZoneTarget>` (`ZoneChangeResult` / `ZoneRecordChangesResult`) so a failure on one zone never discards the zones that succeeded — matching the `RecordResult` pattern. `ZoneOperationFailure` is keyed by `zoneName` (CloudKit identifies the failed item by `zoneID`, not a flat string), and `.get()` throws `CloudKitError.zoneOperationFailed`.

**`modifyZones` (issue #431):** returns a bare `[ZoneChangeResult]` — one entry per zone the server returned, in response order — mirroring how `modifyRecords` returns a bare `[RecordResult]`. `zones/modify` carries no batch-level metadata, so there is deliberately **no** `DatabaseChangesResult`-style wrapper struct. Split the array with the `Array` conveniences `.zones` / `.failures` (`Sources/MistKit/Models/Zones/Array+ZoneChangeResult.swift`; `[RecordResult]` has the parallel `.records` / `.failures` in `Sources/MistKit/Models/Array+RecordResult.swift`). These are concrete `where Element == …` extensions rather than one generic extension over `OperationResult<Success, Target>`, because Swift cannot bind free generic parameters in an extension's `where` clause. The single-zone conveniences `createZone` / `deleteZone` call `.get()` on the entry, so a rejected create or a `ZONE_NOT_FOUND` delete throws `CloudKitError.zoneOperationFailed` carrying the zone name, `serverErrorCode` and `reason` — `createZone` no longer collapses that into a bare `.invalidResponse`, and `deleteZone` no longer reports a failed delete as success.
- `UserIdentity` — `userRecordName: String?`, `nameComponents: NameComponents?`, `lookupInfo: UserIdentityLookupInfo?`
- `UserIdentityLookupInfo` — `emailAddress: String?`, `phoneNumber: String?`, `userRecordName: String?`
- `NameComponents` — full personal name parts (givenName, familyName, nickname, etc.)

**Zone metadata (issue #386):** all four zone responses (`zones/list`, `zones/lookup`,
`zones/modify`, `zones/changes`) share one `Zone` schema in `openapi.yaml` carrying the
three keys Apple's archived ["Zone Dictionary"](https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitWebServicesReference/Types.html)
documents: `zoneID`, `syncToken`, and `atomic`. These surface on `ZoneInfo` as
`syncToken`/`atomic`, both optional — `atomic` is **not** defaulted to `false`, so an
absent key stays distinguishable from an explicit `false`. Note the zone-level
`syncToken` is distinct from the response-level token on `ZoneChangesResult` (which
is `metaSyncToken` on the wire).

`isEager` is **deliberately not modeled**: it appears in no primary Apple source
(neither the archived Web Services reference nor `.agents/docs/cloudkitjs.md`).
Likewise `zones/modify` takes **no** `atomic` request flag and `ZoneOperation` has
**no** create options — Apple documents the request body as `operations` only, and each
operation's `zone` as having "a single `zoneID` key". Do not add these speculatively;
confirm against a live response first.

### CloudKit Management API (issue #135 Phase 1)

Schema export is **not** a CloudKit Web Services endpoint. It is the Management API behind `cktool` / CKTool JS. It has its **own spec, `management-openapi.yaml`**, generated into its own target, `Sources/MistKitManagementOpenAPI/` (never hand-edit), rather than being added to `openapi.yaml`, because it lives on a different host with different auth and error shapes. `CloudKitManagementService` (`Sources/MistKit/Management/`) is the curated wrapper over the generated `Client`, the same way `CloudKitService` wraps `MistKitOpenAPI`: generated types stay out of the public API. Facts below come from Apple's CKTool JS 1.3.2 npm packages (`@apple/cktool.api.database` `exportSchemaOp`, `@apple/cktool.core` `Configuration`, `@apple/cktool.api.base` security schemes); see `.agents/docs/research/135-management-api-request-format.md`.

- Base URL `https://api.icloud.apple.com` (CKTool JS default `serverUrl`), **not** `api.apple-cloudkit.com`.
- Export: `GET /v1/database/teams/{teamId}/containers/{containerId}/environments/{DEVELOPMENT|PRODUCTION}/schema/export` → `200 text/plain` CloudKit Schema Language (same text as `cktool export-schema`). Path segments are percent-encoded (`encodeURIComponent` in CKTool JS). Environment is upper case.
- Auth: header `X-Apple-CloudKit-Management-Token: <token>` only (or the `myacinfo` console cookie). No signing, no API token.
- Errors: JSON `RequestError` `{code, message, reason, detailedMessage?, requestUuid?, retryAfterSeconds?}` → `CloudKitManagementError.requestFailed(ManagementRequestFailure)`; non-JSON → `.httpError`.
- Token: "scoped to a team and user", "default lifespan of one year", revocable in CloudKit Console Settings (Apple, *Automating CloudKit Development*). Required team role is undocumented and still unverified.
- Wrapper plumbing: `ManagementTokenMiddleware` adds the token header; `ManagementErrorBodyMiddleware` buffers non-2xx bodies (≤1 MiB) so a body the generated client couldn't decode as a `RequestError` is still readable for `.httpError`; a body over the cap, or one that fails mid-read, is dropped with a `.warning` on the `network` subsystem naming only the operation, status and error type. There is **no logging middleware**, and a `ClientError` is never rethrown (its description includes the request headers): `CloudKitManagementError.translating(_:)` maps it to the transport's own error, `.httpError`, or `.invalidResponse`. Success bodies are capped at 32 MiB (`.invalidResponse`). `ManagementToken` is redacted in `description`, `debugDescription` and `Mirror`/`dump`.
- `exportSchema(environment:)` parses the text with `CloudKitSchema(parsing:)` (`Sources/MistKit/Models/Schema/`) into record types, fields (`isQueryable`/`isSortable`/`isSearchable`), grants and roles; `exportSchemaText(environment:)` returns the raw text.
- **Verified live on 2026-11-24** (`iCloud.com.brightdigit.MistDemo`, `swift run mistdemo export-schema`): the whole contract held, with the token header alone (no `X-CK-CLIENT`). `RequestError.message` is a kebab-case code (`invalid-or-expired-session`, `authentication-failed`, `authorization-failed`); an unknown or inaccessible container is **403**, not 404; a lower-case environment is 400. No live response carried `detailedMessage` or `retryAfterSeconds`.
- Unit tests use **recorded** fixtures (`Tests/MistKitTests/Management/RecordedManagementFixtures.swift`, request UUIDs scrubbed); only `fullRequestErrorJSON`, which exercises the never-observed optional keys, is hand-written.

**Protocols:**
- `RecordTypeIterating` (`Sources/MistKit/RecordManagement/RecordTypeIterating.swift`) — `forEach(_ action:)` to iterate over CloudKit record types; the `RecordTypeSetType` of `CloudKitRecordCollection`, conformed to by `RecordTypeSet`

### Key Design Principles
1. **Protocol-Oriented**: Define protocols for all major components (TokenManager, NetworkClient, etc.)
2. **Dependency Injection**: Use initializer injection for testability
3. **Error Handling**: Use typed errors conforming to LocalizedError
4. **Sendable Compliance**: Ensure all types are Sendable for concurrency safety

### Logging
MistKit uses [swift-log](https://github.com/apple/swift-log) for cross-platform logging. The package emits to four labeled subsystems; consumers install a `LogHandler` and choose verbosity via `logLevel`.

**Subsystems** (declared in `Sources/MistKit/Extensions/Logger+Subsystem.swift`):

| Label | Use |
|-------|-----|
| `com.brightdigit.MistKit.api`        | CloudKit API operations |
| `com.brightdigit.MistKit.auth`       | Authentication and token management |
| `com.brightdigit.MistKit.network`    | Network errors |
| `com.brightdigit.MistKit.middleware` | HTTP request/response traces (debug-level) |

**Internal usage** (inside MistKit):
```swift
let logger = Logger(subsystem: .api)
logger.debug("…")    // protocol detail
logger.warning("…")
logger.error("…")
```

**For consumers:** install a `LogHandler` (e.g. `StreamLogHandler.standardOutput`) via `LoggingSystem.bootstrap` and set the level per-subsystem. Protocol traces — request/response bodies, headers, query params — are emitted at `.debug`. The middleware guards expensive work (1 MiB body collection, query-param parsing) behind `logger.logLevel <= .debug`, so the default `.info` level pays no overhead.

There is no built-in redaction. Sensitive data (tokens, raw bodies) appears only at `.debug`; control exposure via `logLevel`.

At `.debug` the middleware logs only the first 64 KiB of a JSON response body (`responseBodyLogCap`). A body over the cap is **not** dropped: the consumed prefix is replayed ahead of the untouched remainder through `ReplayingBodyIterator` (`Sources/MistKit/OpenAPI/ReplayingBodyIterator.swift`). Before that helper existed, every debug-level response over 64 KiB failed with "HTTPBody attempted to create a second iterator" — found live when `records/query` on a private default zone with a few hundred KB of records broke only under `--verbose`.

### Asset Upload Transport Design

**⚠️ CRITICAL WARNING: Transport Separation**

When providing a custom `AssetUploader` implementation:
- **NEVER** use the CloudKit API transport (`ClientTransport`) for asset uploads
- **MUST** use a separate URLSession instance, NOT shared with api.apple-cloudkit.com
- **MUST NOT** share HTTP/2 connections between CloudKit API and CDN hosts
- Custom uploaders should **ONLY** be used for testing or specialized CDN configurations
- Production code should use the default implementation (`URLSession.shared`)

**Why URLSession instead of ClientTransport?**

Asset uploads use `URLSession.shared` directly rather than the injected `ClientTransport` to avoid HTTP/2 connection reuse issues:

1. **Problem:** CloudKit API (api.apple-cloudkit.com) and CDN (cvws.icloud-content.com) are different hosts
2. **HTTP/2 Issue:** Reusing the same HTTP/2 connection for both hosts causes 421 Misdirected Request errors
3. **Solution:** Use separate URLSession for CDN uploads, maintaining distinct connection pools

**Design:**
- `AssetUploader` closure type allows dependency injection for testing
- Default implementation uses `URLSession.shared.upload(_:to:)` with separate connection pool
- Tests provide mock uploader closures without network calls
- Platform-specific: WASI compilation excludes URLSession code via `#if !os(WASI)`
- **CRITICAL:** Custom uploaders must maintain connection pool separation from CloudKit API

**Implementation Details:**
- AssetUploader type: `(Data, URL) async throws -> (statusCode: Int?, data: Data)`
- Defined in: `Sources/MistKit/Models/AssetUploading/AssetUploader.swift`
- URLSession extension: `Sources/MistKit/Models/AssetUploading/URLSession+AssetUpload.swift`
- Upload orchestration:
  - `uploadAssets()` - Complete two-step upload workflow → `Sources/MistKit/CloudKitService/CloudKitService+AssetOperations.swift`
  - `requestAssetUploadURL()` - Step 1: Get CDN upload URL → `Sources/MistKit/CloudKitService/CloudKitService+AssetOperations.swift`
  - `uploadAssetData()` - Step 2: Upload binary data to CDN → `Sources/MistKit/CloudKitService/CloudKitService+AssetUpload.swift`

**Asset download — `fileChecksum` is NOT verifiable client-side (issues #466, #473):** `Asset.download(using:)` (`#if !os(WASI)`, macOS 12 / iOS 15+) GETs `downloadURL` via `URLSession` (default `.shared`, same CDN-vs-API pool split as uploads) and returns the bytes unverified: missing/invalid URL → `CloudKitError.missingAssetDownloadURL`, non-2xx → `httpError`. Check `Asset.size` if you need a guard against a truncated download.

#466 originally asked for the bytes to be verified against `fileChecksum`, and #473 implemented that as SHA-256-of-plaintext compared as base64 then hex. **That is not what `fileChecksum` is, and the goal is not achievable.** Verified against a live container (`iCloud.com.brightdigit.MistDemo`/`development`): the value decodes to 21 bytes — a `0x01` version prefix plus a 20-byte digest — so it can never equal a 32-byte SHA-256, and `Asset.download` therefore threw on *every* genuine CloudKit asset (the MistDemo Integration job caught this; unit tests did not, because they built fixtures with the same formula they asserted against). It is minted server-side — MistKit reads it verbatim out of the CDN upload receipt (`CloudKitService+AssetUpload.swift`), the receipt embeds a fragment of it, and Apple's archived reference labels the field only `[SIGNATURE]` with no algorithm. It is deterministic and content-addressed (identical bytes → identical checksum; it doubles as the content address in `downloadURL` and is what `rereferenceAssets` echoes back), so treat it as an identity/caching token. ~1,500 candidate constructions over three byte-exact samples produced zero matches — full write-up in `.agents/docs/research/asset-filechecksum.md`. `Asset.matches(data:)`, `CloudKitError.assetChecksumMismatch`, `missingAssetChecksum` and `AssetChecksumTests` were **removed** rather than deprecated; do not reintroduce plaintext-digest verification. `referenceChecksum`/`wrappingKey` never appear in live responses (encrypted assets are unexercised) and are equally unusable for this. Tests: `AssetDownloadTests`.

**Future Consideration:**
A `ClientTransport` extension could provide a generic upload method, but would need to:
- Handle connection pooling separately for different hosts
- Provide platform-specific implementations (URLSession, custom transports)
- Maintain the same testability via dependency injection

### FilterBuilder Extensions

`FilterBuilder` is split across extension files for maintainability:

- `Sources/MistKit/Models/Queries/FilterBuilder/FilterBuilder.swift` — core comparators (EQUALS, NOT_EQUALS, LESS_THAN, etc.) and IN/NOT_IN
- `Sources/MistKit/Models/Queries/FilterBuilder/FilterBuilder+StringFilters.swift` — string-specific: `beginsWith`, `notBeginsWith`, `containsAllTokens`
- `Sources/MistKit/Models/Queries/FilterBuilder/FilterBuilder+ListMemberFilters.swift` — list-specific: `listContains`, etc.

**IN/NOT_IN serialization:** Uses `ListValuePayload` (`Components.Schemas.ListValuePayload`) to wrap array values, and tags the list's element type explicitly via `cloudKitListType(for:)` (`.STRING_LIST`, `.INT64_LIST`, …). The v1.0.0-alpha.5 fix (issue #192 / PR #205) **added that `type` tag** — without it CloudKit cannot determine the element type and rejects every `.in()` query with `HTTP 400 BadRequestException: Unexpected input`, at any array size. `ListValuePayload` was already in use and was never the problem; the `value` key structure is unchanged. After #481, IN elements are scalar `.value` arities; `cloudKitListType` is total on element kind (a `.list` arity as an IN element yields no tag). Empty IN arrays are sent untagged.

### CloudKit Web Services Integration
- Base URL: `https://api.apple-cloudkit.com`
- Authentication:
  - **Public database**: caller picks per-call via `PublicAuthPreference` carried on `Database.public(_:)`. Either `.requires(.serverToServer)` (key-pair signing — needs `CLOUDKIT_KEY_ID` + `CLOUDKIT_PRIVATE_KEY` or `CLOUDKIT_PRIVATE_KEY_PATH`) or `.requires(.webAuth)` (user-attributed — needs `CLOUDKIT_API_TOKEN` + `CLOUDKIT_WEB_AUTH_TOKEN`). Use `.prefers(_:)` to fall back to whichever cred is configured.
  - **Private / Shared database**: always `CLOUDKIT_API_TOKEN` + `CLOUDKIT_WEB_AUTH_TOKEN` → web-auth (CloudKit rejects S2S on these scopes).
- All operations should reference the OpenAPI spec in `openapi.yaml`
- URL Pattern: `/database/{version}/{container}/{environment}/{database}/{operation}`
- Supported databases: `Database.public(PublicAuthPreference)`, `Database.private`, `Database.shared`
- Environments: `development`, `production`

### Per-call attribution for `.public`

`Database` carries the signing choice when targeting public:

```swift
public enum Database {
  case `public`(PublicAuthPreference)
  case `private`
  case shared
}
```

`PublicAuthPreference` is constructed via two factories — never via the (internal) memberwise init:

- `.prefers(.serverToServer)` — try S2S, fall back to web-auth/API-token if S2S isn't configured.
- `.prefers(.webAuth)` — try web-auth, fall back to S2S if web-auth isn't configured.
- `.requires(.serverToServer)` — must use S2S; throw `missingCredentials(.preferenceRequired)` otherwise.
- `.requires(.webAuth)` — must use web-auth; throw `missingCredentials(.preferenceRequired)` otherwise.

There is **no default** on the operation `database:` parameter — every call must pick explicitly. The `requiresUserContext` flag on the dispatcher is gone; user-context routes (`users/*`) pass `.public(.requires(.webAuth))` directly. See `Sources/MistKit/Authentication/PublicAuthPreference.swift` and `Sources/MistKit/Authentication/Credentials+TokenManager.swift`.

### Testing Strategy
- Use Swift Testing framework (`@Test` macro) for all tests
- Unit tests for all public APIs
- Integration tests using mock URLSession
- Use `#expect()` and `#require()` for assertions
- Async test support with `async let` and `await`
- Parameterized tests for testing multiple scenarios
- See `testing-enablinganddisabling.md` for Swift Testing patterns

### Asset Upload Testing

**Integration Test Requirements:**
- Verify connection pool separation between CloudKit API and CDN
- Test HTTP/2 connection reuse prevention
- Validate 421 Misdirected Request error handling
- Mock uploaders should simulate realistic HTTP responses

**Test Files:**
- `Tests/MistKitTests/CloudKitService/Upload/CloudKitServiceTests.Upload+*.swift`
- `Tests/MistKitTests/Models/AssetUploading/AssetUploadTokenTests.swift`

### MistDemo Integration Test Runner

`Examples/MistDemo/Sources/MistDemoKit/Integration/` provides a live end-to-end test suite that runs against a real CloudKit container:

- `IntegrationTestRunner.swift` — orchestrates all operations (query, create, update, lookup, upload, fetchChanges, lookupZones, discoverUserIdentities)
- `IntegrationTestData.swift` — seed data for integration tests
- `IntegrationTestError.swift` — typed errors for test failures
- `IntegrationTest.swift`, `PhasedIntegrationTest.swift`, and `Tests/` subdirectory — protocol-based phase pipeline introduced in #283

Run via `swift run mistdemo test-public` or `swift run mistdemo test-private` (private database variant). Both commands require valid CloudKit credentials in the config file.

## Important Implementation Notes

1. **Async/Await First**: All network operations should use async/await, not completion handlers
2. **Codable Compliance**: All models should be Codable with custom CodingKeys when needed
3. **CloudKit Types**: Map CloudKit types (Asset, Reference, Location) to Swift types appropriately
4. **Error Context**: Include request/response details in error types for debugging
5. **Pagination**: Implement AsyncSequence for paginated results (queries, list operations)

## OpenAPI-Driven Development

The Swift package uses Apple's swift-openapi-generator to create type-safe client code from the OpenAPI specification. Generated code is placed in the standalone `MistKitOpenAPI` target at `Sources/MistKitOpenAPI/` (`accessModifier: public` so downstream code can `import MistKitOpenAPI` as an escape hatch). It is committed.

> **IMPORTANT: Never manually edit files in `Sources/MistKitOpenAPI/` or `Sources/MistKitManagementOpenAPI/`.** These files are auto-generated from `openapi.yaml` and `management-openapi.yaml`. Any manual edits will be lost when code is regenerated. Instead, modify the spec and regenerate using `./Scripts/generate-openapi.sh` (CI's "Check generated OpenAPI output" job diffs both targets).

The `openapi.yaml` file serves as the source of truth for:
- All available endpoints and their HTTP methods
- Request/response schemas and models
- Authentication requirements
- Error response formats

Key endpoints documented in the OpenAPI spec. All are under
`/database/{version}/{container}/{environment}/{database}/` **except the token endpoints** —
see the `/device/` note below.
- Records: `/records/query`, `/records/modify`, `/records/lookup`, `/records/changes`,
  `/records/resolve`, `/records/accept`
- Zones: `/zones/list`, `/zones/lookup`, `/zones/modify`, `/zones/changes` *(deprecated by
  Apple in favor of `/changes/database`)*
- Changes: `/changes/database`, `/changes/zone`
- Subscriptions: `/subscriptions/list`, `/subscriptions/lookup`, `/subscriptions/modify`
- Users: `/users/caller`, `/users/discover` (POST only; GET is not wrapped — Apple
  returns HTTP 500, see #28), `/users/lookup/email`, `/users/lookup/id`
  *(`/users/lookup/contacts` and `/users/current` are deprecated and unwrapped)*
- Assets: `/assets/upload`, `/assets/rereference`
- Tokens: **`/device/{version}/{container}/{environment}/tokens/create`** and
  `…/tokens/register` — container-scoped, with **no `{database}` segment**. Apple's archived
  reference documents these under `/database/…`, but the live service routes only `OPTIONS`
  there and returns `405 Method Not Allowed` on POST. The working path is the one CloudKit JS
  uses (`setApiModuleName("device")`). See issue #382.

## Reference Documentation

Offline copies of external documentation and planning docs live in `.agents/docs/` (`.claude` symlinks to `.agents`, matching `CLAUDE.md -> AGENTS.md`). **See
[`.agents/docs/README.md`](.agents/docs/README.md) — it is the single router for
that directory**, listing every doc with its size and when to consult it.

Highlights: `webservices.md` is the authoritative CloudKit REST reference;
`swift-openapi-generator.md` and `swift-openapi-runtime.md` cover the generated
client in `Sources/MistKitOpenAPI/`; `QUICK_REFERENCE.md` is the fast lookup for
endpoint shapes, field types, and error codes.

Do not duplicate the per-document breakdown here — it drifts. Add new docs to
the router instead.

### MistDemo Documentation

- **Swift Configuration Reference** (`.agents/docs/mistdemo/swift-configuration-reference.md`) - Guide for using Swift Configuration in MistDemo
- **Official Swift Configuration Docs** (`.agents/docs/swift-configuration.md`) - Full API reference

### CloudKit Schema Language

**cloudkit-schema-reference.md** - CloudKit Schema Language Quick Reference
- **Primary use**: Working with text-based .ckdb schema files
- **Contains**: Complete grammar, field options, data types, permissions, common patterns, MistKit-specific notes
- **Consult when**: Reading/modifying schemas, understanding indexing, designing record types

**sosumi-cloudkit-schema-source.md** - Apple's Official Schema Language Documentation
- **Primary use**: Authoritative reference for CloudKit Schema Language
- **Contains**: Full grammar specification, identifier rules, system fields, permission model
- **Consult when**: Understanding schema fundamentals, resolving syntax questions

### Comprehensive Schema Guides

For detailed schema workflows and integration:

- **AI Schema Workflow** ([`CelestraCloud/.claude/AI_SCHEMA_WORKFLOW.md`](https://github.com/brightdigit/CelestraCloud/blob/mistkit/.claude/AI_SCHEMA_WORKFLOW.md), in the standalone CelestraCloud repo) - Comprehensive guide for understanding, designing, modifying, and validating CloudKit schemas with text-based tools
- **Quick Reference** (`Examples/SCHEMA_QUICK_REFERENCE.md`) - One-page cheat sheet with syntax, patterns, cktool commands, and troubleshooting

## Examples

The `Examples/` directory contains working applications that dogfood MistKit-under-development (see also the README "Examples" list). These are MistKit-dev test beds, not end-user deployment templates.

### SwoopMistKit (BushelCloud) — the canonical MistKit pattern demonstration

`Examples/SwoopMistKit/` (git subrepo of [brightdigit/SwoopMistKit](https://github.com/brightdigit/SwoopMistKit), formerly `brightdigit/BushelCloud`; the package inside is still named `BushelCloud`) is the most complete reference implementation of MistKit's core patterns — the backend that syncs macOS restore images, Xcode, and Swift versions for the [Bushel app](https://getbushel.app):

- **Server-to-Server authentication** — loading an ECDSA `.pem` key and wiring `ServerToServerAuthManager` into `CloudKitService` (`Sources/BushelCloudKit/CloudKit/BushelCloudKitService.swift`, `PEMValidator.swift`).
- **Batch / chunked record operations** — working within CloudKit's 200-operations-per-request limit and aggregating results across batches (`CloudKit/SyncEngine.swift`, `CloudKit/BushelCloudKitService.swift`).
- **Multi-source data integration** — fetching and deduplicating from many upstream APIs (`DataSources/` — IPSW, MESU, AppleDB, XcodeReleases, SwiftVersion, …; `DataSourcePipeline+Deduplication.swift`).
- **CloudKit reference usage** — creating and resolving reference fields between record types (`DataSources/DataSourcePipeline+ReferenceResolution.swift`, `Extensions/XcodeVersionRecord+CloudKit.swift`).
- **Cross-platform logging** — swift-log with MistKit's subsystem organization (`Configuration/BushelConfiguration.swift`).

### MistDemo — interactive auth & endpoint demo

`Examples/MistDemo/` is a CLI + App + Web demo exercising the beta.2 endpoint surface with web-auth token capture. See the project-level "MistDemo Commands" section above.

## Import Conventions

Every `import` statement must carry an explicit access modifier — `internal import X` or `public import X`. Bare `import X` is forbidden. Default to `internal`; use `public import` only when the module's types appear in this file's `public` API (e.g. `public import HTTPTypes` where `HTTPRequest` is part of a `public` signature).

Exceptions:
- `@testable import …` is its own modifier — no `internal`/`public` prefix.
- `Sources/MistKitOpenAPI/` is generated by swift-openapi-generator and currently emits a single bare `import HTTPTypes` in `Client.swift`. The generator doesn't expose an `accessModifierOnImports` setting yet, so that one line is a documented carve-out (SwiftLint already excludes this directory).

The convention is not lint-enforced (SwiftLint has no rule for import visibility), so it's a reviewer responsibility plus the precedent set by the codebase after #159.

## Additional Notes
- We are using explicit ACLs in the Swift code
- type order is based on the default in swiftlint: https://realm.github.io/SwiftLint/type_contents_order.html
- Anything inside [CONTENT] [/CONTENT] is written by me

## Release Process

Full runbook: `.agents/skills/release/SKILL.md` (invoke as `/release`). Mechanical
checks live in `Scripts/release.sh`; `make release-preflight` / `release-check` wrap
the common ones.

**Naming — the one rule to internalize:**

```text
release branch  v1.0.0-beta.5   ← with v
release tag      1.0.0-beta.5   ← without v
```

Tags are lightweight and unprefixed; branches are prefixed. `setup-mistkit` resolves
`MISTKIT_BRANCH` via `git ls-remote`, which matches **tags as well as branches**, so
pinning the wrong kind of ref succeeds silently and greens example CI without ever
compiling the code under release. The requirement inverts at release time: before the
merge the pin must be the **branch**, after publishing it must be the **tag**. Assert
with `./Scripts/release.sh pins --expect-branch v1.0.0-beta.5` before the merge and
`./Scripts/release.sh pins --expect-tag 1.0.0-beta.5` after publishing.

**Three standing guardrails:**

1. **Never tag without notes.** `./Scripts/release.sh verify-tag <tag> --at HEAD` must
   pass before `git tag`. Both 1.0.0-beta.3 and 1.0.0-beta.4 were tagged with no
   `ReleaseNotes.md` section of their own; the `Release Check` workflow re-asserts this
   after any tag push.
2. **Archive before merging under squash.** Under squash-merge, squashed commits can
   become unreachable from `main` — the pre-merge archive tag is the preservation
   mechanism. Release branches themselves are retained after publication.
3. **Release notes are a flat bullet list for new entries.** No `###` category
   subsections; sections from beta.1–beta.4 predate this and are left as they are.

The release PR is the documented merge-commit case (feature PRs are always rebase or
squash), but confirm the shape with the human before merging.

Worktrees are managed with `git trees` (`add` / `rm` / `list` / `clean`), never raw
`git worktree`.

## Memory & Corrections Convention

Versioned, in-repo agent memory is the source of truth for how to work in this repo. Read both stores at the start of every session before doing work:

| Store | Path | Purpose |
|-------|------|---------|
| Corrections log | `.agents/agent-notes.md` | Append-only standing always/never directives and human corrections (one line per entry; newest at bottom; supersede by editing/removing the stale line) |
| Project memory | `.agents/memory/` (+ `MEMORY.md` index) | One markdown file per project-scoped fact (decisions, constraints, gotchas, context not in code/git history); keep the index in sync; update/delete wrong entries |

**Proactive maintenance:** when the human corrects you or gives an always/never instruction, append to `.agents/agent-notes.md` without being asked. When you learn a durable project fact, write a memory file under `.agents/memory/` and add a one-line index entry in `MEMORY.md`.

**No native/global project memory:** `.agents/memory/` replaces Claude Code's `~/.claude/projects/<project>/memory/`, Cursor memories, and similar stores for this project. Do not save project-scoped memories there. The only allowed native-store entry is a pointer that memories live in-repo at `.agents/memory/`. (`.claude` is a symlink to `.agents` so tools expecting `.claude/` continue to work transparently.)

### Wire format, retry hints, schema text (Mistico #119)

- **Public wire codecs** (`Sources/MistKit/Models/WireFormat/`): `WireFieldValue` (`{"value": …, "type": …}`, `nil` = cleared field `{"value": null}`), `WireRecordOperation`, `ModifyRecordsRequestBody`. `FieldTypeTagging.whenRequired` matches what MistKit sends; `.always` tags every value like a response. Deletes write only `recordName` + `recordChangeTag`. `RecordOperation.clearedFields` goes out as `{"value": null}` (the `ClearedValue` member of `FieldValueRequest.value` in `openapi.yaml`).
- **Errors**: `ErrorResponse.retryAfter`/`redirectURL` decode onto `CloudKitError.throttled(reason:retryAfter:)`, `.tryAgainLater(reason:retryAfter:)`, `.authenticationRequired(reason:redirectURL:)` (defaulted associated values). Public `reason`, `retryAfter`, `redirectURL`, `isRetryable`. MistKit never retries.
- **Zones**: `lookupRecords`/`lookupAllRecords` take `zoneID:`; `Reference.zoneID` is sent only outside `_defaultZone`; `RecordInfo.zoneID` comes from the response.
- **Queries**: `QueryFilter.near(_:_:distance:)` (meters, `Filter.distance`), `QueryFilter.recordName(equals:)` / `(notEquals:)` (`___recordID` as REFERENCE), `FilterComparator` + `SchemaFieldType.allowedComparators` + `requiresSortableIndex`.
- **Schema text**: `CloudKitSchema.schemaText` writes the `cktool` layout and round-trips with `init(parsing:)`; `annotatingSourceLines()`, `SchemaField.sourceLine`/`SchemaRecordType.sourceLine` (ignored by `==`), `writtenIdentifier(_:)` quoting, `SchemaField.implicitSystemFields`, `fieldsIncludingImplicit`, `SchemaPrimitiveType.canBeEncrypted`; models are `Codable` with `var` properties. Parser strictness: bare `_names` and `GRANT`/`PREFERRED`/`QUERYABLE`/`SORTABLE`/`SEARCHABLE` must be quoted; trailing `,` before `)` and a missing final `;` are tolerated; duplicates and `ENCRYPTED` on a non-encryptable type are errors.
