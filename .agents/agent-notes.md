# Agent Notes

Standing always/never directives and corrections from the human. Agents must read this file at the start of every session before doing work.

## How to maintain

- Append one line per directive **proactively** (without being asked) whenever the human makes a correction or gives an always/never instruction.
- Newest lines at the bottom.
- One line per entry.
- When a directive supersedes an earlier one, update or remove the stale line rather than leaving both.

## Directives

- ALWAYS read `.agents/agent-notes.md` and `.agents/memory/MEMORY.md` at the start of every session before doing work.
- ALWAYS append corrections and always/never directives to `.agents/agent-notes.md` proactively; ALWAYS write project-scoped facts to `.agents/memory/` (with an index line in `MEMORY.md`).
- NEVER store project-scoped memories in a native or global memory system (Claude Code `~/.claude/projects/*/memory/`, Cursor memories, etc.) — use `.agents/memory/` in this repo instead.
- NEVER run bare `git stash`/`git stash pop`/`git stash drop` in this repo — the stash stack is shared across ALL worktrees, so a pop in one worktree can bury or restore another branch's WIP; commit to your own branch instead.
- CI: in-development Swift branches (e.g. 6.4 snapshots) belong IN the `build-ubuntu` matrix as a swift entry carrying an `image` override (ConfigKeyKit pattern: `{"version":"6.4","image":"swiftlang/swift:nightly-6.4.x"}` plus a `container:` fallback expression) — NEVER as a separate job. Supersedes the earlier "no nightly toolchains" directive.
- Repo-wide CI version bumps (Xcode/simulator/toolchain) DO extend into the `Examples/` subrepos — update `Examples/SwoopMistKit` (the BushelCloud package) in the same pass rather than deferring them to their own repos.
- Follow sibling brightdigit repos (e.g. ConfigKeyKit) for current CI workflow shape before inventing a new one.
- Feature-branch PRs: NEVER merge-commit. ALWAYS rebase if the PR has exactly 1 commit (`gh pr merge --rebase`); ALWAYS squash if it has 2+ commits (`gh pr merge --squash`). Count commits before merging.
- Release PRs (a `v*` release branch into `main`) are the one merge-commit case — the "never merge-commit" rule above covers FEATURE PRs only; still confirm the shape with the human before merging.
- NEVER tag a release before its `ReleaseNotes.md` section exists in the tree being tagged — run `./Scripts/release.sh verify-tag <tag> --at HEAD` first (beta.3 and beta.4 both shipped tags with no notes).
- Release notes are a FLAT bullet list for **new** entries — do not add `###` category subsections; preserve the existing beta.1–beta.4 sections.
- NEVER delete a released beta branch — after publication, create the next beta branch from `main` with `git trees add`.
- ALWAYS manage worktrees with `git trees` (`add`/`rm`/`list`/`clean`), never raw `git worktree`.
- MistKitConfiguration#1 is merged and `1.0.0-beta.1` is tagged (ConfigKeyKit `1.0.0-beta.3`). The published `main` manifest must stay tag-only — `dependency-policy.yml` enforces this on non-draft PRs to `main`. Branch pins live on the `mistkit-beta.5` integration branch, which must NEVER be merged to `main` or tagged.
- MistDemo's own `resolveBool` may now be replaced by ConfigKeyKit `read(_:)`: the boolean fix (ConfigKeyKit#8) shipped in `1.0.0-beta.3` (2026-08-31). Verify behaviour before swapping; this supersedes the earlier "keep resolveBool until tagged" directive.
- `git subrepo push Packages/MistKitConfiguration` refuses ("new changes upstream") and would clobber the standalone `url:` MistKit line with the monorepo `path:` overlay; push subrepo-only changes by applying them to a clone of the standalone repo instead, then record the pushed SHA in `.gitrepo`'s `commit =`.
- NEVER switch `Examples/*/Package.swift` to a tagged `from:` just because a monorepo package was released — the Examples dogfood UNRELEASED MistKit and must keep `path:` for every in-monorepo package, with CI rewriting them to branch-HEAD `revision:` pins via `setup-mistkitconfiguration` (takes both `mistkit-branch` and `mistkitconfiguration-branch`). A published tag is for downstream consumers, not for the Examples.
- `Packages/MistKitConfiguration` is scaffolding for the `v1.0.0-beta.5` release line ONLY. Feature PRs merge into `v1.0.0-beta.5` with the subrepo intact; the release PR `v1.0.0-beta.5` → `main` MUST delete it (and its `examples.yml` lane) so no MistKit release ships a package tracking that same unreleased release.
- MistKitConfiguration test gaps belong in `Packages/MistKitConfiguration/` (subrepo) or the standalone `brightdigit/MistKitConfiguration` repo — NEVER add MKC unit tests to the monorepo root `Tests/` or chase MKC patch coverage in MistKit's codecov upload; `codecov.yml` already ignores that path.
- Lint findings for agents: use `LINT_REPORT=1 ./Scripts/lint.sh` (human summary on stderr + JSON between `### MISTKIT_LINT_REPORT_* ###` markers on stdout) or `LINT_REPORT=json ./Scripts/lint.sh` (JSON only on stdout). Report mode is read-only and walks swift-format, SwiftLint, `swift build`, and Periphery; all four lint tools run with `--strict` so any warning or error fails the pipeline; success requires exit 0 and `summary.totalFindings == 0`. See `.agents/skills/fix-lint/SKILL.md`.
- Prefer force unwraps (`!`) over verbose `guard let … else { preconditionFailure }` for compile-time-known-safe values (constant URL literals, test fixtures); suppress lint with `swift-format-ignore: NeverForceUnwrap` plus a `swiftlint:disable force_unwrapping` / `swiftlint:enable force_unwrapping` block when a doc comment sits between the disable and the unwrap (`:next` only when the unwrap is the immediate next line).
- NEVER use `Task.sleep(for:)` / `Duration` clocks in MistKitTests — package deployment target is iOS 14 (and peers); use `Task.sleep(nanoseconds:)` instead (CI iOS simulator build failed on CourierTests for this).
- NEVER reintroduce `RetryPolicy` / client retry-with-jitter in MistKit — it was deliberately removed (#148 lineage); rate-limit honoring is fine, retries are not.
- ALWAYS treat MistDemo (web UI + `test-public` / `test-private` integration phases) as the live-verification oracle for CloudKit wire behavior: endpoints and facts those flows exercise count as live-confirmed — do NOT re-flag them as unproven / needs-a-live-container.
- Before writing any synthesis/analysis document, READ the existing `.agents/memory/` files and the `WhatCloudKitGotWrong` / `WhatTheAIGotWrong` DocC articles first — they are the prior art and the new work must cross-reference (corroborate/sharpen/contradict) them rather than restate or duplicate them.
- MistDemo is the live-verification oracle for CloudKit wire behavior: anything exercised via the MistDemo web interface or `test-public` / `test-private` integration phases counts as live-confirmed — do NOT re-flag those as "unproven" / "needs a live container" (including users/caller, shares resolve/accept, assets/rereference/ASSETID, ownerRecordName, zone payloads). Prefer MistDemo over lagging `openapi.yaml` hedges; the `WhatCloudKitGotWrong` / `WhatTheAIGotWrong` DocC articles' "Still open"/Limitations were refreshed against MistDemo on the talk branch.
- The 2026-09-08 removal of the top-level `docs/` tree (folded into README + the DocC catalog) needed NO archive tag — Leo's call; the squash-merge preservation rule means *ask*, not *always tag*.
- Long-form guides, the talk write-up, and retrospectives live in `Sources/MistKit/Documentation.docc/` (published on Swift Package Index) — do NOT recreate a top-level `docs/` directory for prose; every DocC code sample must be copied from current source, not from older docs.
- `.agents/memory/_raw/` (uncurated archaeology reports + `recovered/`) was removed 2026-09-09 at Leo's request — do NOT recreate an uncurated holding pen under `.agents/memory/`; findings go straight into named memory files or GitHub issues.
- #481 FieldValue lists: prefer `Arity<T>` (`.value`/`.list`) on each kind over a parallel `FieldValue.List` enum; deprecated polyfills for **scalar** constructions only (`.string(_: String)` → `.value`); do **not** polyfill old `.list([FieldValue])` — break list call sites cleanly. Research: `.agents/docs/research/481-homogeneous-list-without-duplicate-enums.md`.
- **On macOS only**, when swiftly has no toolchain matching the pinned `.swift-version`, run Swift via `xcrun` (`xcrun swift build`/`test`) — the swiftly-managed `swift` crashed swift-frontend on the root package. `xcrun` is an Xcode tool and does NOT exist on Linux: Ubuntu CI and Linux agents invoke `swift` directly.
- MistDemo config: REUSE a value `.env` already carries (e.g. `DEVELOPMENT_TEAM` for the team ID) via an explicit-env `OptionalConfigKey(cli:env:)` instead of adding a second `CLOUDKIT_`-prefixed copy of the same value; keep `.env.example` in step with any new key.
- MistKit is in beta and breaking changes are expected: docs and release notes NEVER need migration guides/paths — state the current behaviour (flagging a break in ReleaseNotes is enough).
- `.agents/` is the canonical agent configuration directory and `.claude` is a relative symlink to `.agents` (mirroring `CLAUDE.md -> AGENTS.md`) — NEVER split files across separate `.agents/` and `.claude/` directories.
