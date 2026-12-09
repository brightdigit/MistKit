# [MK-305] Sign & publish `BrightDigit.MistKit` `.nupkg` to NuGet.org (and GitHub Packages pre-release feed)

| Field | Value |
| :--- | :--- |
| **Plan ID** | `MK-305` |
| **Phase** | Phase 3B — Automated Package Registry Publishing |
| **GitHub Action** | Create new issue |
| **Blocked By** | [`MK-303`](MK-303-native-artifacts-ci-and-release.md) |
| **Unblocks** | None |
| **Labels** | `platform:windows`, `release`, `packaging` |

---

## Context & Motivation

.NET and WinUI 3 developers install dependencies via `dotnet add package BrightDigit.MistKit`. Publishing from the immutable Phase 3A `.nupkg`/`.snupkg` using NuGet.org Trusted Publishing (GitHub OIDC) or scoped API keys — plus optional Authenticode signing for enterprise Windows SmartScreen/AppLocker policies — delivers frictionless installation with SourceLink debugging symbols.

## Required Repository Secrets / External Setup

- Reserved `BrightDigit` prefix / package ownership on NuGet.org.
- NuGet.org Trusted Publishing OIDC policy bound to `brightdigit/MistKit` (`publish-registries.yml`) or `NUGET_API_KEY` in the `release` GitHub environment.
- *(Optional)* Azure Trusted Signing / certificate secrets for Authenticode `.dll` & `.nupkg` signing.

## Affected Files

- `dotnet/src/BrightDigit.MistKit/BrightDigit.MistKit.csproj` (NuGet package metadata, `PackageReadmeFile`, `PublishRepositoryUrl`, `EmbedUntrackedSources`, deterministic build properties)
- `Scripts/publish-nuget.ps1` *(new)*
- `.github/workflows/publish-registries.yml`

## Implementation Tasks

1. Enrich `BrightDigit.MistKit.csproj` with complete NuGet metadata (`PackageId`, `Authors`, `PackageLicenseExpression` (`MIT`), `PackageProjectUrl`, `RepositoryUrl`, `PackageTags`, embedded NuGet `README.md`, and `Microsoft.SourceLink.GitHub`).
2. Write `Scripts/publish-nuget.ps1`:
   - Download `BrightDigit.MistKit.<ver>.nupkg`, `.snupkg`, and `SHA256SUMS.txt` from the GitHub Release and verify SHA-256 + provenance attestation.
   - If signing credentials are configured in the environment, sign the package (`dotnet nuget sign` with RFC 3161 timestamp server) and verify via `dotnet nuget verify --all`.
   - Push to GitHub Packages (`https://nuget.pkg.github.com/brightdigit/index.json`) for all tags (including pre-releases) and push to NuGet.org (`https://api.nuget.org/v3/index.json`) with `--skip-duplicate`.
3. Add a post-publish verification step waiting for NuGet indexing and running `dotnet add package BrightDigit.MistKit --version <ver>` in an isolated temp directory.

## Acceptance Criteria

- [ ] Pre-release tags (`-beta.*`, `-rc.*`) automatically publish as NuGet pre-release versions without breaking stable channel consumers.
- [ ] `BrightDigit.MistKit` passes NuGet Package Explorer health checks (SourceLink, deterministic build, symbol package `.snupkg`, embedded README, and license).

## Related Issues & References

- Blocked by: [`MK-303`](MK-303-native-artifacts-ci-and-release.md)
- Roadmap index: [`../README.md`](../README.md)
