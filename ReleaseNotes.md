## 1.0.0-beta.7

* Tests: add `records/modify`, `records/query`, and JSON mismatch coverage for `*_LIST` tags (#509) by @leogdion in https://github.com/brightdigit/MistKit/pull/520
* CI: test only `xcode-27` (`/Applications/Xcode_27.2.app`) on macOS, update CodeQL to `xcode-27` (`swift build --disable-sandbox`), and switch from Swift `6.4` nightly to released Swift `6.4` (`6.4.3` for static Linux) by @leogdion in https://github.com/brightdigit/MistKit/pull/521

**Full Changelog**: https://github.com/brightdigit/MistKit/compare/1.0.0-beta.6...1.0.0-beta.7

## 1.0.0-beta.6

* **Breaking:** `FieldValue`'s `Codable` now encodes and decodes only the CloudKit field dictionary with its type, `{"value": …, "type": …}` (`WireFieldValue` with `.always` tagging), so every kind round-trips (TIMESTAMP, BYTES, whole-valued DOUBLE, empty lists). Bare JSON values (`"Hi"`, `5`, `[…]`) and untagged dictionaries are now decoding errors, and JSON written by earlier versions' untagged encoding (e.g. an encoded `RecordInfo`) no longer decodes. `QueryDescriptor.Condition` uses plain `Codable`; its saved format is unchanged. CloudKit requests and responses are unaffected (`FieldValueRequest` / `FieldValueResponse`). MistDemo's web API and JSON output use the tagged shape. Migration: re-encode any `FieldValue` / `RecordInfo` JSON you persisted with an earlier version, or produce the tagged shape with `WireFieldValue` / `WireRecord` (#511) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* **Breaking:** `FieldValue` lists are homogeneous by construction: each kind now carries `FieldValue.Arity<T>` (`.value(T)` / `.list([T])`) — `.string(.value("a"))`, `.string(.list(["a", "b"]))` — and `case list([FieldValue])` is removed, so a mixed or nested list can't be built and an empty list keeps its element type. List writes always send their `*_LIST` type tag. Migration: the old scalar factories (`.string("a")`, `.int64(1)`, …) still compile as deprecated shims that forward to `.value`; replace `.list([.string("a"), .string("b")])` with `.string(.list(["a", "b"]))` (or `FieldValue.list(of:)` / `emptyList(of:)` when the kind is only known at runtime); update `switch`es to match `.string(.value(let s))` / `.string(.list(let xs))`; read lists with `stringListValue`, `int64ListValue`, … (`stringValue` and friends now return `nil` for a list); and use `listElements` in place of the deprecated `listValue` (#481) by @leogdion in https://github.com/brightdigit/MistKit/pull/484
* Add encrypted-field support: `isEncrypted` on `FieldValueRequest`/`FieldValueResponse` and a name-keyed `encryptedFields` set on `RecordOperation`/`RecordInfo`; every encrypted field is sent with an explicit `type` (CloudKit rejects untagged encrypted writes), and public-database, reference and asset encrypted writes are rejected client-side. MistDemo adds `probe-encrypted` and `create --encrypted-fields` (#392) by @leogdion in https://github.com/brightdigit/MistKit/pull/485
* Fix "HTTPBody attempted to create a second iterator" on `.debug`-level responses over 64 KiB (`ReplayingBodyIterator`) by @leogdion in https://github.com/brightdigit/MistKit/pull/485
* Add `CloudKitManagementService`, a client for the CloudKit Management API (the service behind `cktool`): `exportSchemaText(environment:)` and `exportSchema(environment:)` download a container's schema with a `ManagementToken` and parse it into `CloudKitSchema`. Errors are `CloudKitManagementError` (`requestFailed(ManagementRequestFailure)`, `httpError`, `invalidResponse`, `invalidSchema`). The client is generated from a new `management-openapi.yaml` into a new `MistKitManagementOpenAPI` product, separate from `openapi.yaml` because the service has a different host, auth and error shape. The token is never logged or printed, and an error body too large or broken to read is dropped with a `.warning` that names only the operation, status and error type. MistDemo adds `export-schema` (`CLOUDKIT_MANAGEMENT_TOKEN`, team from `DEVELOPMENT_TEAM`) (#135) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Add CloudKit Schema Language support: `CloudKitSchema(parsing:)`, `CloudKitSchema(contentsOf:)` and `schemaText` (round-trips the `cktool` layout), source-line annotations, `FieldType` / `SchemaFieldType.resolved`, merged grants, and schema sources (`ExportedSchemaSource`, file and inferred sources) (#502) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Add `QueryDescriptor`, an editable `Codable` query model, with an NSPredicate-format parser and validation against a schema; `QueryFilter.near(_:_:distance:)`, `QueryFilter.recordName(equals:)` / `(notEquals:)`, `FilterComparator` and `SchemaFieldType.allowedComparators` (#500) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Add public wire codecs: `WireFieldValue`, `WireRecord`, `WireRecordDocument`, `WireRecordOperation`, `ModifyRecordsRequestBody` and `FieldTypeTagging` (#503) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Add `modifyAllRecords(_:atomicZones:database:batchSize:)`, which groups operations by zone, chunks them and throws `CloudKitError.modifyIncomplete(completed:unsent:underlying:)` on failure or cancellation; and `queryRecordPages(...)`, a stream of query pages that stops when the server repeats a continuation marker (#504) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Add `CloudKitError.invalidFieldValue(recordName:fieldName:underlying:)`: `modifyRecords` throws it, with nothing sent, when a field holds a `NaN` or infinite number, and `modifyAllRecords` checks every request before sending the first (finding a non-finite number without encoding, so each request is encoded once), so an operation that fails a client-side check (a non-finite number, an encrypted field the database can't take, an unconvertible operation) saves nothing. Add the `RecordFieldErrorContext` protocol (`recordName`, `fieldName`), adopted by `CloudKitError` and `ConversionError`, and `CloudKitError(encodingError:recordNames:)` to name the record and field behind an `EncodingError` from the wire types by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Add `CloudKitService.verifyCredentials()`, which checks each configured credential concurrently, and `fetchWebAuthSignInURL()`, which returns only an `https` `apple.com` / `icloud.com` sign-in page (#505) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Add `zoneID:` to `lookupRecords` / `lookupAllRecords`, `RecordInfo.zoneID` from responses, `Reference.zoneID` (sent only for a reference outside `_defaultZone`), and retry hints on `CloudKitError` (`retryAfter`, `redirectURL`, `isRetryable`; MistKit still never retries) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* **Breaking:** `listZones`, `lookupZones`, `fetchDatabaseChanges`, `fetchAllDatabaseChanges`, `fetchRecordZoneChanges`, `fetchAllRecordZoneChanges` and the deprecated `fetchZoneChanges` / `fetchAllZoneChanges` no longer default `database:` to `.private`; pass the database explicitly, like every other operation. Migration: add `database: .private` to calls that relied on the default by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Fix `rereferenceAsset(fromRecord:field:toRecord:…zoneID:database:)` looking up and updating the target record in the default zone instead of the given `zoneID` by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Deprecate `lookupUsersByEmail(_:)` and `lookupUsersByRecordName(_:)`, which wrap Apple-deprecated `users/lookup/*` endpoints; use `discoverUserIdentities(lookupInfos:)` or `discoverAllUserIdentities(lookupInfos:batchSize:)` by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Make `FieldValue`, `Reference`, `Asset`, `Location`, `ZoneInfo`, `RecordInfo` and `RecordTimestamp` `Hashable`, `RecordInfo` and `ZoneInfo` `Identifiable`, and `Environment` `CaseIterable` (#501) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Fix server-to-server signing of body-less requests: CloudKit expects the hash of empty data, so every signed GET failed with `AUTHENTICATION_FAILED` (#507) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Add `ConversionError.integerOutOfRange(fieldName:value:)`: on 32-bit platforms (WASI) an `INT64` value that doesn't fit in `Int` now throws instead of trapping by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Make the transport-accepting `CloudKitService` initializers public: pass any OpenAPIRuntime `ClientTransport` (`transport:`), for example AsyncHTTPClient on the server or a recording transport in tests by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Add generic record and zone helpers moved over from Mistico: `RecordOperation.saving(_:)`, `RecordOperation(operationType:recordType:recordName:fieldUpdates:…)` and `RecordOperation.clearedFields` (a `nil` field update is sent as `{"value": null}`), `RecordInfo.replacing(…)` and `zoneOrDefault`, `ZoneID.isDefaultZone`, `ZoneInfo.isAtomic`, `QueryResult.hasMore`, `Database.Scope`, `CloudKitError.completedResults` / `unsentOperations`, and `CKDBHighlighter` for schema-text syntax highlighting by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Fix building for Mac Catalyst: `OpenAPIURLSession` was gated to a platform list that left out `.macCatalyst`, so any Catalyst app using MistKit failed with "Unable to resolve module dependency: 'OpenAPIURLSession'"
* CI and toolchain: pin Android and the lint jobs to ubuntu-24.04 (`ubuntu-latest` is now Ubuntu 26.04), drop windows-2025 and Swift 6.2 on Windows (6.2 aborts emitting the test target, #488), move the Xcode 27 lanes to Xcode 27.2, run the example-schema tests on WASI and Android, and pin `.swift-version` to Swift 6.4.2 for local and cloud development (Swift 6.3.x can't build against the macOS 27.2 SDK; CI lanes set their own toolchains, still Swift 6.1–6.4) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Examples: `Examples/BushelCloud` is now `Examples/SwoopMistKit`, following the repo's rename to [brightdigit/SwoopMistKit](https://github.com/brightdigit/SwoopMistKit), and `Examples/CelestraCloud` is removed; CelestraCloud continues as its [standalone repo](https://github.com/brightdigit/CelestraCloud) by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Documentation: add DocC guides for Building Queries, Batching and Pagination, Syncing Changes, Sharing and Users, Working with Assets, Subscriptions and Notifications, Managing Schemas, and Encoding Records as JSON, and link them from the README by @leogdion in https://github.com/brightdigit/MistKit/pull/511
* Documentation: revise the "CloudKit as Your Backend" article against the iOSDevUK recording, add the talk PDF and a table of contents, and skip the 1.5 MB SizeLimits test on WASM (#480, #482, #483) by @leogdion in https://github.com/brightdigit/MistKit/pull/480, https://github.com/brightdigit/MistKit/pull/482 and https://github.com/brightdigit/MistKit/pull/483

**Full Changelog**: https://github.com/brightdigit/MistKit/compare/1.0.0-beta.5...1.0.0-beta.6

## 1.0.0-beta.5

* Represent `FieldValue.bytes` as `Data` instead of a base64 `String` (#467)
* Add `Asset.download(using:)`, which fetches an asset's `downloadURL` from the CDN and returns the bytes, plus `CloudKitError.missingAssetDownloadURL`. `fileChecksum` turned out to be a server-minted identity token rather than a digest of the file, so no client-side checksum verification is offered — check `Asset.size` to guard against truncation (#466, #473)
* Add `VALIDATE` to `Reference.Action` for CloudKit Web Services reference dictionaries (#464)
* Consume rotated web auth tokens from the `X-Apple-CloudKit-Web-Auth-Token` response header via a new `TokenManager.didReceiveRotatedWebAuthToken(_:)` requirement, defaulted to a no-op so existing conformances keep compiling (#462, #463)
* Model the zone payload fields confirmed live in #444: `ZoneInfo.zoneType` (a closed `ZoneType` enum that throws `ConversionError.unrecognizedZoneType` on unknown wire values) and `ZoneInfo.deleted`, so change feeds surface tombstones (#444)
* Fix `ownerRecordName` never decoding on zone payloads — `ZoneID` read the wire key as `ownerName`, so shared-zone owners were always `nil` (#444)
* Add an optional `zoneID:` parameter to `createRecord`, `updateRecord`, `deleteRecord`, and `uploadAssets`, so writes and asset uploads can target custom and shared zones (#454)
* Round `[Date]` list elements and nested `Location.timestamp` values to whole milliseconds on the way out, matching the scalar path, and make the list conversion an exhaustive `default`-free switch so a new `FieldValue` case fails the build instead of writing an empty list
* Extract the shared CloudKit credential configuration glue into a separate `MistKitConfiguration` package and converge the examples on typed configuration keys (#407, #455)
* MistDemo: expose `zoneName`/`zoneOwner` on the web query panel and add zone-aware writes plus a live shared-zone round-trip phase (#438, #453, #454)
* Documentation: add the "CloudKit as Your Backend" talk as a DocC article with its screenshots, plus new guides for request signing, field type polymorphism, deploying MistKit, and the two retrospectives (What CloudKit Got Wrong, What the AI Got Wrong); re-verify every existing catalog article against current source; link the guides and talk resources from the README; remove the top-level `docs/` directory (#447)
* Add a repeatable release runbook, address code review fixes, coverage, and lint tooling, and fix the MistDemo Integration static build for Swift 6.4 (#460, #461, #475)

**Full Changelog**: https://github.com/brightdigit/MistKit/compare/1.0.0-beta.4...1.0.0-beta.5

## 1.0.0-beta.4

### Change Tracking
* Add changes/database and changes/zone endpoints; deprecate zones/changes (#401, #47, #46) by @leogdion in https://github.com/brightdigit/MistKit/pull/429
* modifyZones per-zone failures (#431) + zones/changes metaSyncToken (#430) by @leogdion in https://github.com/brightdigit/MistKit/pull/443

### Zones & Queries
* Add confirmed zone metadata (syncToken, atomic) to zone schemas (#386) by @leogdion in https://github.com/brightdigit/MistKit/pull/427
* Add custom/shared zone support to the query path (#146) by @leogdion in https://github.com/brightdigit/MistKit/pull/426

### Sharing
* Add records/resolve and records/accept share operations (#41, #42) by @leogdion in https://github.com/brightdigit/MistKit/pull/428

### API Cleanup
* Remove deprecated API, model server error codes, refactor FieldValue conversion, add cloud toolchain (#424, #421, #378, #358, #295) by @leogdion in https://github.com/brightdigit/MistKit/pull/424

### MistDemo & Tooling
* Add phone-number support to MistDemo web users/discover (#398, #399) by @leogdion in https://github.com/brightdigit/MistKit/pull/425
* Clear two Linux build warnings (#433) by @leogdion in https://github.com/brightdigit/MistKit/pull/442

### Tooling & CI
* Xcode 26.6 / simulator 26.5, and Swift 6.4 in the ubuntu matrix by @leogdion in https://github.com/brightdigit/MistKit/pull/432
* Add Xcode 27 / OS 27.0 platform lanes alongside the 26.x lanes by @leogdion in https://github.com/brightdigit/MistKit/pull/434
* Cancel superseded runs on the five unguarded workflows by @leogdion in https://github.com/brightdigit/MistKit/pull/435
* Beta.4 housekeeping: CodeFactor removal, example subrepo/CI pins (Swift 6.4 nightly), sharee auth-tokens, custom-zone query hardening (#445), CelestraCloud Swift 6.4 migration, and BushelCloud CodeQL drop by @leogdion in https://github.com/brightdigit/MistKit/commit/c5a4cd04f9512964596411c80589984d24b4e1b8

**Full Changelog**: https://github.com/brightdigit/MistKit/compare/1.0.0-beta.3...1.0.0-beta.4

## 1.0.0-beta.3

### API & Request Options
* Add documented request options to query/modify/changes (#383 #384 #385) by @leogdion in https://github.com/brightdigit/MistKit/pull/412
* Validate complex/list response type tags against value shape (#376) by @leogdion in https://github.com/brightdigit/MistKit/pull/411

### Correctness & Safety
* Reduce cyclomatic complexity in `FieldValue+Codable`, drop lint disable (#154) by @leogdion in https://github.com/brightdigit/MistKit/pull/414

### Dependencies
* Remove vendored ConfigKeyKit subrepo; depend on it remotely by @leogdion in https://github.com/brightdigit/MistKit/pull/417
* Adopt configkeykit in CelestraCloud by @leogdion in https://github.com/brightdigit/MistKit/pull/406

### Tooling & CI
* Skip windows-2025 Swift 6.1/6.2 in CI matrix (MSVC 14.51 STL needs Clang 20) by @leogdion in https://github.com/brightdigit/MistKit/pull/418
* Drop obsolete scheme input from example workflows (#403) by @leogdion in https://github.com/brightdigit/MistKit/pull/413
* Removing Scheme from Workflow by @leogdion in https://github.com/brightdigit/MistKit/pull/404

### MistDemo & Docs
* Fix MistDemoApp build: explicit inits for `NoteEditView` & `RecordDetailView` by @leogdion in https://github.com/brightdigit/MistKit/pull/420
* docs(mistdemo): note Apple 2FA "Allow shows no code" workaround by @leogdion in https://github.com/brightdigit/MistKit/pull/422
* Docs: record content-based CloudKit subscription uniqueness finding (#387) by @leogdion in https://github.com/brightdigit/MistKit/pull/416
* Docs: APNs token endpoints route under `/device/` not `/database/` (#382) by @leogdion in https://github.com/brightdigit/MistKit/pull/415
* Small Correction by @leogdion in https://github.com/brightdigit/MistKit/pull/355

**Full Changelog**: https://github.com/brightdigit/MistKit/compare/1.0.0-beta.2...1.0.0-beta.3

## 1.0.0-beta.2

### Subscriptions & Push Notifications
* Push Notifications & Subscriptions epic — `listSubscriptions`, `lookupSubscriptions`, `modifySubscriptions`, `createAPNsToken`, `registerAPNsToken` by @leogdion in https://github.com/brightdigit/MistKit/pull/381

### Zones
* Zone API: `createZone`, `deleteZone`, `fetchAllZoneChanges` by @leogdion in https://github.com/brightdigit/MistKit/pull/367
* `list-zones`, `modify-zones`, discover, and validate by @leogdion in https://github.com/brightdigit/MistKit/pull/368

### Assets
* Implement `assets/rereference` endpoint and API by @leogdion in https://github.com/brightdigit/MistKit/pull/393

### Batch Conveniences
* Auto-chunking conveniences for batch operations (`lookupAllRecords`, `discoverAllUserIdentities(lookupInfos:batchSize:)`) by @leogdion in https://github.com/brightdigit/MistKit/pull/389

### Correctness & Safety
* Tag and validate ambiguous `FieldValue` scalar types (`TIMESTAMP`, `BYTES`, `DOUBLE`) by @leogdion in https://github.com/brightdigit/MistKit/pull/377
* Make response→domain conversion failures loud; add `RecordResult` by @leogdion in https://github.com/brightdigit/MistKit/pull/372
* Pre-1.0.0 correctness & safety hardening by @leogdion in https://github.com/brightdigit/MistKit/pull/357
* Style & error audit: explicit import access + scoped flake gates by @leogdion in https://github.com/brightdigit/MistKit/pull/363

### Tooling, MistDemo & Docs
* Scaffold MistDemo (CLI + App + Web) for v1.0.0-beta.2 endpoints by @leogdion in https://github.com/brightdigit/MistKit/pull/371
* Wire landed MistKit endpoints into the MistDemo web app by @leogdion in https://github.com/brightdigit/MistKit/pull/396
* `setup-mistkit`: pin to resolved revision by @leogdion in https://github.com/brightdigit/MistKit/pull/380
* Enable MistDemo integration workflow on `claude/**` branches by @leogdion in https://github.com/brightdigit/MistKit/pull/374

**Full Changelog**: https://github.com/brightdigit/MistKit/compare/1.0.0-beta.1...1.0.0-beta.2

## 1.0.0-beta.1

### Querying & Sync
* Add query pagination support with continuation markers by @leogdion in https://github.com/brightdigit/MistKit/pull/306
* Add operation classification and batch sync result tracking by @leogdion in https://github.com/brightdigit/MistKit/pull/296
* `paginationLimitExceeded` now carries accumulated records by @leogdion in https://github.com/brightdigit/MistKit/pull/326

### Authentication & User Identity
* Refactor AuthenticationMiddleware so each Authenticator applies itself by @leogdion in https://github.com/brightdigit/MistKit/pull/294
* Strengthen environment and database configuration validation by @leogdion in https://github.com/brightdigit/MistKit/pull/293
* Add public + web-auth user-identity endpoints (`fetchCaller`, `discoverAllUserIdentities`, `lookupUsersByEmail`, `lookupUsersByRecordName`) by @leogdion in https://github.com/brightdigit/MistKit/pull/315

### Error Handling
* Improve error handling: typed TokenManagerError and safe RecordOperation conversion by @leogdion in https://github.com/brightdigit/MistKit/pull/305
* Move CloudKitResponseType default implementations to protocol extension by @leogdion in https://github.com/brightdigit/MistKit/pull/292

### Concurrency
* Replace custom AsyncChannel with swift-async-algorithms by @leogdion in https://github.com/brightdigit/MistKit/pull/280

### MistDemo
* MistDemo: --database flag + demo-errors command by @leogdion in https://github.com/brightdigit/MistKit/pull/282
* Refactor IntegrationTestRunner into protocol-based phase pipeline by @leogdion in https://github.com/brightdigit/MistKit/pull/283
* MistDemo improvements: test split, CRUD, auth fix, native app by @leogdion in https://github.com/brightdigit/MistKit/pull/271 / https://github.com/brightdigit/MistKit/pull/273
* Interactive MistDemo: web toggle + native app refresh by @leogdion in https://github.com/brightdigit/MistKit/pull/332

### Tooling, CI & Docs
* First draft revision of docs by @leogdion in https://github.com/brightdigit/MistKit/pull/268
* Docs refresh + CI fixes by @leogdion in https://github.com/brightdigit/MistKit/pull/309
* Test suite improvements for v1.0.0-beta.1 by @leogdion in https://github.com/brightdigit/MistKit/pull/286 / https://github.com/brightdigit/MistKit/pull/287
* CI Updates for May 2026 by @leogdion in https://github.com/brightdigit/MistKit/pull/277
* Fail lint job when any command fails, not only in STRICT mode by @leogdion in https://github.com/brightdigit/MistKit/pull/303
* Fix CI failures + review nits from PR #298 by @leogdion in https://github.com/brightdigit/MistKit/pull/322
* Add MistDemo-Integration workflow for live CloudKit runs by @leogdion in https://github.com/brightdigit/MistKit/pull/345
* v1.0.0-beta.1 follow-ups + CI fixes by @leogdion in https://github.com/brightdigit/MistKit/pull/343

**Full Changelog**: https://github.com/brightdigit/MistKit/compare/1.0.0-alpha.5...1.0.0-beta.1

## 1.0.0-alpha.5

* Add lookupZones, fetchRecordChanges, and uploadAssets operations by @leogdion in https://github.com/brightdigit/MistKit/pull/204
* Fix QueryFilter IN/NOT_IN serialization by @leogdion in https://github.com/brightdigit/MistKit/pull/205
* Migrate server-side CloudKit tutorial content by @leogdion in https://github.com/brightdigit/MistKit/pull/248

**Full Changelog**: https://github.com/brightdigit/MistKit/compare/1.0.0-alpha.4...1.0.0-alpha.5
