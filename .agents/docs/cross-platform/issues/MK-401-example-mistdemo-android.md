# [MK-401] Build `Examples/MistDemoAndroid` reference app (Kotlin, Jetpack Compose, Custom Tabs, Keystore)

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-401` |
| **Phase** | Phase 4 — Sample Applications & Developer Documentation |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-301`](MK-301-android-aar-m2repo-packaging.md) |
| **Unblocks** | [`MK-403`](MK-403-multiplatform-developer-docs.md) |
| **Labels** | `platform:android`, `examples` |

---

## Context & Motivation

Mirrors `Examples/MistDemo`'s `MistDemoApp` capabilities on Android so Kotlin developers have a production blueprint for CloudKit Web Services authentication, asset handling, incremental zone sync, and iCloud Advanced Data Protection (ADP) error UX.

## Affected Files

- `Examples/MistDemoAndroid/**` *(new standalone Gradle project consuming `com.brightdigit:mistkit-android` or local `m2repo` override)*
- `.github/workflows/examples.yml`

## Implementation Tasks

1. Scaffold a single-activity Jetpack Compose app (`minSdk = 28`, `targetSdk = 35`) using `Note` records matching `Examples/MistDemo/Sources/MistDemoApp/Models/Note.swift`.
2. Implement end-to-end CloudKit Web Auth:
   - Public database read without sign-in (`APICredentials(apiToken)`).
   - "Sign in with iCloud" flow calling `fetchWebAuthSignInUrl()`, opening Chrome Custom Tabs, handling the App Link / deep-link redirect callback (`ckWebAuthToken`), and persisting rotated tokens in `KeystoreTokenStorage`.
3. Demonstrate private database custom zone creation, `Note` CRUD, image `Asset` upload/download, and incremental `fetchRecordZoneChanges` backed by persisted sync tokens.
4. Implement dedicated error handling UI for `CloudKitException.AccessDeniedException` when `isAdvancedDataProtectionDisabled == true` (explaining Apple's Web Services ADP limitation clearly to end users).
5. Add an Android build check to `.github/workflows/examples.yml`.

## Acceptance Criteria

- [ ] `Examples/MistDemoAndroid` builds cleanly in CI (`./gradlew assembleDebug testDebugUnitTest`) against the locally built `m2repo` artifact.
- [ ] Includes a self-contained `Examples/MistDemoAndroid/README.md` covering CloudKit Console API Token callback setup and `local.properties` configuration.

## Related Issues & References

- Blocked by: [`MK-301`](MK-301-android-aar-m2repo-packaging.md)
- Unblocks: [`MK-403`](MK-403-multiplatform-developer-docs.md)
- Related issue: `#486` (Advanced Data Protection web-auth limitation)
- Roadmap index: [`../README.md`](../README.md)
