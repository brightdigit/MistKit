# Outline

Chapter skeleton. Headings mirror the article / slide order as a starting point — reorder, merge or cut freely.

Transcript timestamps reference [`sources/transcript/iosdevuk-2026.srt`](../sources/transcript/iosdevuk-2026.srt) / [`iosdevuk-2026.txt`](../sources/transcript/iosdevuk-2026.txt) (38:49 recording; pre-talk mic check & host intro run `00:00–02:35`).

| ID | Chapter | Article § | Slides | Transcript | Target | Status |
|----|---------|-----------|--------|------------|--------|--------|
| 00 | Cold open | — | | — *(see hooks below)* | | draft |
| 01 | What is CloudKit | What is CloudKit | | `02:35–07:20` | | draft |
| 02 | What is CloudKit Web Services | What is CloudKit Web Services | | `07:20–08:38` | | draft |
| 03 | Why server-side CloudKit | Why server-side CloudKit | | `08:38–12:31` | | draft |
| 04 | Building MistKit | Building MistKit | | `12:31–20:10` | | draft |
| 05 | Authentication | Authentication | | `20:10–29:11` | | draft |
| 06 | Field type polymorphism | Field type polymorphism | | `29:14–31:13` | | draft |
| 07 | Error handling | Error handling | | `31:14–33:07` | | draft |
| 08 | Deployment | Deployment | | `33:08–35:08` | | draft |
| 09 | What's next / outro | What's next | | `35:09–36:52` | | draft |

## 00 · Cold open

- Custom YouTube hook (not in the conference talk intro, which starts with a live Nintendo Direct / Apple event joke at `01:45–02:35`).
- Candidate framing hooks from the talk:
  - `[08:40]` *"Why on earth would you ever want to do CloudKit on the server?"*
  - `[12:31]` *"MistKit is basically the CloudKit framework for Linux, Windows, Android."*
  - `[13:54]` Apple's CloudKit Web Services docs haven't been updated in *"over 10 years"* — so how do you turn decade-old prose into a type-safe Swift library?
  - `[07:45]` *"Converting documentation to, not implementation, but a different documentation."*

## 01 · What is CloudKit

*Transcript: `02:35–07:20`*

- `[02:50]` Time travel to WWDC 2014 (ice bucket challenges, Luigi Mario Kart stare, Swift's debut, and CloudKit): *"why do we have to build a backend?"*
- `[04:01]` Zero-friction Xcode setup: check the CloudKit capability box and name a container.
- `[04:22]` CloudKit Console for schemas, indexes, and records (rows/tuples).
- `[04:56]` The 9 field types (`Int`/`Double` vs Objective-C `NSNumber`, `CLLocation`, `Reference`, `Asset`, `List`, and `BYTES` inline blobs vs `ASSET` file uploads).
- `[05:29]` SQL-like text schema language + scripting with a management token (`cktool`).
- `[06:00]` CloudKit hierarchy: Container → Environment (`development` / `production`) → Database (`private` per-user vs `public` global) → Zone → Record.
- `[07:01]` Quick look at a native SwiftUI app querying records and built-in metadata.

## 02 · What is CloudKit Web Services

*Transcript: `07:20–08:38`*

- `[07:20]` Talk roadmap: what CloudKit Web Services is, why use it server-side, converting docs to an OpenAPI spec, Swift challenges, and what's next.
- `[07:59]` CloudKit Web Services REST API overview: composing URLs and requests across CloudKit operations.
- `[08:18]` CloudKit JS as Apple's JavaScript frontend wrapping CloudKit Web Services for browsers.
- *(Editing note: the "docs haven't changed in over 10 years" beat is spoken at `[13:49–14:15]` — consider moving it here to set up the tension early.)*

## 03 · Why server-side CloudKit

*Transcript: `08:38–12:31`*

- `[08:38]` *"Why on earth would you ever want to do CloudKit on the server?"* — two real-world stories (private DB + public DB).
- `[08:54]` **Private database — Heartwitch**: Apple Watch app streaming heart rate to a Vapor server → WebSocket → OBS stream overlay (built to explore two quirky platforms: watchOS + server-side Swift).
  - `[10:03]` Built before Sign in with Apple; *"there's no way I'm going to make people type in their username and password on the Apple Watch."*
  - `[10:25]` 99% of Watch users are already signed into iCloud → Watch writes its ID to the user's private DB; website signs in with CloudKit JS to get a web auth token so Vapor can read the Watch record.
- `[11:11]` **Public database — Bushel**: macOS VM app needing a catalog of Apple restore images (versions, signing status, Xcode/Swift compatibility) where Apple provides no single list.
  - `[11:59]` Scheduled GitHub job scours upstream sources and writes the catalog to CloudKit's public database; the Bushel app just queries CloudKit.

## 04 · Building MistKit

*Transcript: `12:31–20:10`*

- `[12:31]` Introducing **MistKit**: *"basically the CloudKit framework for Linux, Windows, Android"* built on CloudKit Web Services.
- `[12:56]` **MistDemo** test bed walkthrough (recorded video): switching side-by-side between MistKit server and CloudKit JS to verify parity (adding records, uploading images, querying public DB).
- `[13:49]` Why hand-writing a client was painful: archived docs untouched for *"over 10 years"*, verifying stale docs, relearning CloudKit architecture, server-to-server crypto (*"I really am not an expert on encryption"*), and supporting both server (Vapor/Hummingbird) and client (CLI) stacks.
- `[15:07]` **Swift OpenAPI Generator**: takes an OpenAPI spec and generates Swift code for both SwiftNIO (server) and `URLSession` (client). Brief OpenAPI primer (`15:33–16:14`: metadata, server URLs, paths, schemas) and ecosystem transports (`16:40`).
- `[17:05]` **Turning docs into `openapi.yaml` with AI**: *"a little Claude, a little Cursor"* — format-to-format translation is what LLMs are genuinely good at.
  - `[18:01]` Bonus: the resulting `openapi.yaml` works for any language (Java, Python, PHP, Go, Dart, Smalltalk), not just Swift.
- `[18:25]` **Abstraction layer**: after talking with Honza (Swift OpenAPI Generator maintainer), generated code works great *"but it's not exactly great if you're building a Swift library"* → wrap it in a Swift-friendly API.
- `[19:06]` **AI pitfalls & live testing**: context windows, hallucinations, over-eager AI; unit tests aren't enough — prove every endpoint with live CLI integration tests (public + private) and the MistDemo web UI (`[20:04]`: *"if you're doing anything with AI, actually test it out yourself"*).

## 05 · Authentication

*Transcript: `20:10–29:11`*

- `[20:10]` Framing the three Swift challenges: authentication, field-type polymorphism, and error handling.
- `[20:24]` On iPhone, iCloud auth is automatic; outside Apple's ecosystem you manage credentials explicitly across three methods.
- `[20:46]` **API token**: created in CloudKit Console → Security → Tokens & Keys; sent in query string (or CloudKit JS config). *"Really doesn't give you that much, but it does open the door for you to do web authentication."*
- `[21:52]` **Web auth token**: obtained via CloudKit JS sign-in button (Face ID / Touch ID popup) using either `postMessage` (`window.addEventListener('message', ...)`) or URL redirect callback; attached alongside the API token in the query string.
  - `[23:11]` Native Apple device shortcut: `CKFetchWebAuthTokenOperation` (plus a clean Swift 6 `async`/`await` wrapper at `[23:46]`).
- `[23:58]` **Server-to-server**: *"This is a hard one. I'm not an encryption expert."* Generate P-256 private key, extract public key (`pbcopy`), paste into Console, save the Key ID.
- `[24:52]` **OpenAPI `ClientMiddleware`**: intercept outgoing requests before sending; modeled cleanly as `TokenManager` + `Authenticator`:
  - `[26:30]` API token: append query item.
  - `[26:49]` Web auth token: URL-encode `+`, `/`, `=` before appending query items.
  - `[27:18]` Server-to-server: buffer request body upfront, compute SHA-256 base64 body hash, format ISO 8601 date, combine `date:bodyHash:subpath`, sign with private key, attach the 3 CloudKit request headers.

## 06 · Field type polymorphism

*Transcript: `29:14–31:13`*

- `[29:14]` Working with dynamically structured JSON in strongly-typed Swift (audience shoutout: GraphQL at `[29:29–29:43]`).
- `[29:52]` CloudKit JSON ambiguity: JavaScript numbers don't distinguish `Int` vs `Double`.
- `[30:02]` MistKit's `FieldValue` enum + custom `Location` (avoiding Core Location dependency), `Reference` (action + `recordName`), and `Asset` (file upload returning a `downloadURL`) structs.
- `[30:52]` Modeling polymorphism in `openapi.yaml` with `oneOf` plus an optional `type` attribute (including list element types).

## 07 · Error handling

*Transcript: `31:14–33:07`*

- `[31:14]` The best-documented part of CloudKit Web Services: a clean table of error codes (*"really easy for me to understand and really easy for AI to understand"*).
- `[31:34]` Uniform JSON error payload (`uuid`, `serverErrorCode` aligned with HTTP status code, `reason`) → OpenAPI `ErrorResponse` → generated Swift types.
- `[32:08]` **The HTTP 500 mystery**: `Discover all user identities` returns HTTP 500 on both CloudKit Web Services and Apple's own CloudKit JS (deprecated in native CloudKit, never removed from archived Web Services docs). Filed Apple Feedback like a *"good Apple citizen"*.

## 08 · Deployment

*Transcript: `33:08–35:08`*

- `[33:08]` Deploying Bushel's restore-image sync as a scheduled cron job in **GitHub Actions** (pattern generalizes to any cron scheduler).
- `[33:28]` Storing CloudKit Key ID and private key (raw PEM or base64-encoded) in GitHub repository secrets.
- `[33:47]` Composite GitHub Action: downloads pre-built Swift binary (or builds fallback) and runs on a stock GitHub Ubuntu runner.
- `[34:28]` Configuration via `swift-configuration` (environment variables for secrets, CLI arguments for non-secrets).
- `[34:41]` Payoff in **Bushel**: scheduled sync tracks new OS releases, bug fixes, and betas, surfacing signed vs unsigned status directly in the app.

## 09 · What's next / outro

*Transcript: `35:09–36:52`*

- `[35:09]` MistKit is feature-complete against CloudKit Web Services; open GitHub issues and invitation for community testing/contributions.
- `[35:24]` Rapid recap of the full arc (CloudKit → Web Services → OpenAPI + AI → auth, polymorphism, errors → GitHub Actions deployment).
- `[35:48]` *"One more thing"* plugs: Bushel (Mac App Store), AtLeast / Passive Timer (TestFlight, Apple Watch), BrightDigit, Empower Apps podcast, and repo link / QR code.

## Q&A / Bonus Material

*Transcript: `36:59–38:37`*

- `[37:34–38:37]` **Third-party auth servers & bearer tokens**: An attendee asks about configuring authentication via a third-party authentication server (e.g., Sign in with Apple / Sign in with Google) after seeing the bearer-token middleware example. Good clarifying beat to keep in mind for Chapter 05: server-side Swift auth libraries (Imperial, JWTKit, Hummingbird Auth) authenticate users to *your* server, while CloudKit private/shared DB access still requires a CloudKit web auth token.
