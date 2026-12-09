# [MK-304] Promote & GPG-sign Android artifacts to Maven Central (`com.brightdigit:mistkit-android`)

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-304` |
| **Phase** | Phase 3B — Automated Package Registry Publishing |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-303`](MK-303-native-artifacts-ci-and-release.md) |
| **Unblocks** | None |
| **Labels** | `platform:android`, `release`, `packaging` |

---

## Context & Motivation

> **Design Principle — Build Once, Promote Everywhere:** Phase 3B **never recompiles** Swift, JNI, C#, or C++ code. Every publishing job downloads the verified, checksummed Phase 3A assets from the corresponding GitHub Release, validates `SHA256SUMS.txt` and GitHub build provenance, applies registry-required cryptographic signatures, and publishes idempotently.

Android developers expect one-line Gradle consumption (`implementation("com.brightdigit:mistkit-android:<version>")`) from `mavenCentral()`. Sonatype Central Portal requires verified `com.brightdigit` namespace ownership, complete POM metadata (`<licenses>`, `<scm>`, `<developers>`), a `-sources.jar`, a `-javadoc.jar` (generated via Dokka), detached ASCII-armored GPG `.asc` signatures, and `.md5`/`.sha1` checksums on every file in the deployment bundle.

## Required Repository Secrets / External Setup

- Verified `com.brightdigit` namespace in Sonatype Central Portal.
- GitHub `release` environment secrets: `MAVEN_CENTRAL_USERNAME`, `MAVEN_CENTRAL_TOKEN`, `GPG_SIGNING_KEY`, `GPG_SIGNING_PASSWORD`.

## Affected Files

- `android/mistkit-android/build.gradle.kts` (Dokka javadoc jar, POM metadata, `signing` plugin configuration)
- `Scripts/publish-maven-central.sh` *(new)*
- `.github/workflows/publish-registries.yml` *(new)*

## Implementation Tasks

1. Configure `org.jetbrains.dokka` in `android/mistkit-android/build.gradle.kts` so Phase 3A's `mistkit-android-m2repo-<ver>.zip` already includes `mistkit-android-<ver>-sources.jar`, `mistkit-android-<ver>-javadoc.jar`, `.module`, and compliant `.pom` metadata.
2. Write `Scripts/publish-maven-central.sh`:
   - Download `mistkit-android-m2repo-<ver>.zip` and `SHA256SUMS.txt` from the GitHub Release tag (`gh release download <tag>`).
   - Verify SHA-256 digest and `gh attestation verify`.
   - Generate detached GPG `.asc` signatures (`gpg --batch --yes --pinentry-mode loopback --detach-sign --armor`) and `.md5` / `.sha1` files for every artifact in `com/brightdigit/mistkit-android/<ver>/`.
   - Repackage the signed tree and upload via Sonatype Central Portal API (`POST https://central.sonatype.com/api/v1/publisher/upload?publishingType=AUTOMATIC`), polling deployment status until `PUBLISHED` (or `VALIDATED` when `dry_run=true` on `-beta` / `-rc` testing).
3. Wire `publish-maven-central` job into `.github/workflows/publish-registries.yml` triggered on `release: types: [published]` and manual `workflow_dispatch`.

## Acceptance Criteria

- [ ] `dry_run` mode passes Sonatype Central Portal validation checks (`VALIDATED` state) with zero POM, Javadoc, checksum, or GPG signature errors.
- [ ] Published release resolves cleanly in a standalone Gradle project using only `repositories { google(); mavenCentral() }`.

## Related Issues & References

- Blocked by: [`MK-303`](MK-303-native-artifacts-ci-and-release.md)
- Roadmap index: [`../README.md`](../README.md)
