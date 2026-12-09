# Memory Index

Project-scoped agent memory for MistKit. This directory **replaces** any native or global memory feature for this project (Claude Code `~/.claude/projects/<project>/memory/`, Cursor memories, knowledge stores, etc.). Do **not** save project-scoped memories there — write them here so they are versioned, reviewable, and shared across agents and teammates.

## Convention

- One markdown file per fact worth remembering: decisions, constraints, gotchas, and context that is **not** derivable from the code or git history.
- Each fact gets a one-line entry in this index (link + short summary).
- Update or delete memory files that turn out to be wrong; do not leave stale entries.
- Native/global stores may hold **exactly one** pointer memory: that project memories live in-repo at `.agents/memory/` (`.claude` symlinks to `.agents`).

## Index

- [CloudKit archived endpoints not in local docs](reference_cloudkit_archived_endpoints.md) — Verify CloudKit endpoints (e.g. assets/rereference) against Apple's archived reference, not just .claude/docs/webservices.md
- [CloudKit Zone Dictionary has exactly 3 keys](reference_cloudkit_zone_dictionary.md) — archived docs: zoneID/syncToken/atomic; live change feeds also carry `deleted` + `zoneID.zoneType`; wire owner key is `ownerRecordName` (issue #444)
- [wasm CI failure signatures](reference_wasm_ci_signatures.md) — Two distinct wasm failures: silent exit-1 (OOM on big test target) vs curl exit-7 (SDK download flake, just re-run)
- [Windows 6.2 MistKitTests emit abort](reference_windows_62_mistkittests_emit_abort.md) — Swift 6.2 Windows silent exit-1 while emitting MistKitTests; gate tip-over test bodies with `#if` + `Issue.record` (not actor revert)
- [Swift Testing availability guard](feedback_swift_testing_availability.md) — Never annotate @Suite types with @available; use guard #available inside @Test functions instead
- [GitHub Action pinning preference](feedback_action_pinning.md) — Use @v<major> for brightdigit-owned actions; pin third-party actions explicitly
- [CI Swift matrix preferences](feedback_ci_swift_matrix.md) — Keep Swift 6.1 in full matrix; in-dev Swift branches (6.4 snapshots) ride in the build-ubuntu matrix via an `image` override (ConfigKeyKit pattern), never a separate job
- [Test parent type — enum vs struct](feedback_test_parent_enum_vs_struct.md) — Use enum only when the type-under-test has multiple test files; otherwise simple struct
- [Explicit access modifier on every import](feedback_explicit_import_access.md) — Always write `internal import Foo` etc.; never bare `import Foo`
- [Capture follow-up findings in issues, not code](feedback_findings_to_issues_not_code.md) — When verification surfaces an out-of-scope fix, write it up on the relevant GitHub issue and stop; don't expand the current PR
- [@available semantics: deprecated vs unavailable](feedback_available_semantics.md) — Use `@available(*, unavailable)` for not-yet-ready APIs; `deprecated` is reserved for symbols that have been replaced
- [Tests and linting before commit/push](feedback_test_lint_before_commit.md) — Always run swift build + swift test + swift-format + swiftlint locally before commit/push; don't rely on CI
- [OpenAPI extension filename convention](feedback_openapi_extension_filenames.md) — New files in Extensions/OpenAPI/ use bare TypeName.swift; drop the +MistKit suffix
- [No silent policy defaults](feedback_no_silent_policy_defaults.md) — Parameters that encode meaningful policy (signing method, attribution) must be non-defaulted; prefer @available(*, deprecated) overloads to defaults
- [Sendable API fallback over @available bump](feedback_sendable_api_fallback.md) — Prefer dual-path #available + nonisolated(unsafe) cached fallback over bumping @available when cascade is wide
- [Examples/ dir is MistKit-dev dogfooding](project_examples_dir_is_for_mistkit_dev.md) — the SwoopMistKit (BushelCloud) Example tests MistKit-under-development; their MISTKIT_BRANCH pin & setup-mistkit wiring aren't end-user deployment patterns
- [Check merge strategy before release deletions](feedback_check_merge_strategy_before_release_deletions.md) — Squash/rebase merge means git history alone won't preserve removed files; archive branch+tag is load-bearing, not optional
- [Feature PRs: squash or rebase, never merge](feedback_feature_pr_merge_squash_or_rebase.md) — 1 commit → rebase; multiple commits → squash; never `gh pr merge --merge` for feature branches
- [CI-only flake gate](feedback_ci_only_flake_gate.md) — Gate cooperative-executor flake helpers (e.g. isFlakyTimeoutSimulator) on ProcessInfo CI env AND platform, so local sim runs stay strict
- [Conditional withKnownIssue overload](feedback_conditional_known_issue_overload.md) — Prefer a `withKnownIssue(when:isIntermittent:_:)` overload over duplicating bodies in if/else around the wrap
- [setup-X action lives in repo X](feedback_setup_action_lives_in_owned_repo.md) — A `setup-<package>` composite action belongs in the package's own repo (like setup-mistkit lives in MistKit), referenced remotely by consumers
- [Skip git history on repo extraction](feedback_skip_history_on_repo_extraction.md) — When lifting code to a new subrepo, clean copy is fine; don't propose subtree split / filter-repo
- [macOS APNs entitlement key](project_macos_aps_entitlement_key.md) — macOS needs `com.apple.developer.aps-environment`; iOS uses `aps-environment`. codesign silently strips the wrong-platform key.
- [RecordResult pattern throughout API](feedback_record_result_pattern_throughout.md) — Surface per-item modify failures with the RecordResult success-or-failure pattern everywhere (subscriptions, zones…), not just records
- [Subrepo-local fixes belong in the subrepo](feedback_subrepo_fixes_belong_in_subrepo.md) — Changes isolated to an Example subrepo (e.g. CelestraCloud copyright headers) go in that subrepo's own repo, not a parent MistKit branch
- [Subrepo directive is about local hygiene only](feedback_subrepo_directive_scope.md) — cross-cutting changes originating in the parent DO belong on a parent branch; don't over-apply the subrepo rule
- [beta.4 worktree layout](project_beta4_worktree_layout.md) — Remaining v1.0.0-beta.4 issues are developed in parallel worktrees under MistKit.git/wt-<branch>, PR'd to the v1.0.0-beta.4 base
- [#419 already fixed in beta.3](project_419_fixed_in_beta3.md) — MistDemoApp view inits shipped in 5a58120; verified building on macOS Swift 6.3.2, do not re-implement
- [Never git stash in this multi-worktree repo](feedback_never_git_stash_multiworktree.md) — The stash stack is shared across worktrees; a pop in one can bury a sibling branch's WIP. Commit instead.
- [cloudkit.share wire casing](project_cloudkit_share_record_type_casing.md) — Live API wants `cloudkit.share` (lowercase k); archived docs' `cloudKit.share` yields "Cannot share - no such record exists to share"
- [MISTKIT_BRANCH pin resolves tags too](project_mistkit_branch_pin_resolves_tags.md) — `git ls-remote` matches tags; a tag value silently pins the old release and greens example CI without testing the branch
- [MistKit release process](project_release_process.md) — Branch `vX` vs tag `X`; pins invert at release; retain release branches; notes are a flat bullet list for new entries
- [Use git trees, not git worktree](feedback_use_git_trees_not_git_worktree.md) — Manage worktrees with `git trees add/rm/list/clean`; `add` pushes to origin unless `--no-push`
- [git trees add bases new worktrees on main](reference_git_trees_add_bases_on_main.md) — not on the invoking worktree's branch; reset onto the intended base, then first push needs --force-with-lease
- [Examples workflow tracks subrepo tools-version](feedback_examples_workflow_tracks_tools_version.md) — MistDemo/SwoopMistKit/MKC are tools-version 6.4; examples.yml + MistDemo.yml use 6.4 nightly / Xcode 27
- [ConfigKey bases must be dash-case](reference_configkey_cli_flag_dash_case.md) — snake_case silently breaks CLI flags and secret redaction; ENV works either way, so it hides the bug
- [ConfigKeyKit ConfigValueReading](reference_configkeykit_configvaluereading.md) — ConfigKeyKit#1 shipped in-core in 1.0.0-beta.2; there is no ConfigKeyKitConfiguration package
- [Path-package identity is the directory name](project_path_package_identity_collision.md) — a `path:` MistKit + a transitive `url:` MistKit = duplicate-target build failure; resolve still succeeds
- [MistKitConfiguration subrepo overlay](project_mistkitconfiguration_subrepo_overlay.md) — Package.swift differs by one line between monorepo and standalone; `git subrepo push` clobbers it
- [Dogfood pins are branch pins, not tags](project_dogfood_pins_are_branch_pins_not_tags.md) — tagging a monorepo package does NOT mean Examples switch to `from:`; they keep `path:` and CI pins both deps to branch HEADs
- [MistKitConfiguration integration branch](project_mkc_integration_branch.md) — subrepo tracks `mistkit-beta.5`; it is beta.5-line scaffolding and must be DELETED in the `→ main` release PR
- [Draft-gated CI needs ready_for_review](reference_draft_gated_ci_needs_ready_for_review.md) — an `if: draft == false` job stays `skipped` forever unless `types:` lists `ready_for_review`; re-running replays the stale payload
- [FieldValue.bytes is domain Data](project_fieldvalue_bytes_is_base64_string.md) — wire/generated BytesValue stays base64 String; do not infer .bytes from untagged strings
- [RetryPolicy deliberately removed](project_retry_policy_deliberately_removed.md) — do not reintroduce client retry-with-jitter (#148 lineage); rate-limit honoring is fine
- [MistDemo is the live-verification oracle](project_mistdemo_is_live_verification_oracle.md) — web UI + test-public/test-private count as live-confirmed; do not re-flag covered CloudKit wire facts as unproven
- [MistDemo container has no schema auto-create](project_mistdemo_no_schema_autocreate.md) — unknown fields fail `BAD_REQUEST "Field X not found"`; that says nothing about the value sent (#481)
- [List responses use `*_LIST`, empty lists round-trip as `[]`](project_cloudkit_list_response_type_is_star_list.md) — live S2S: `STRING_LIST`+`[]` present on read; openapi `FieldValueResponse` flat `LIST` is wrong (#481)
- [FieldValue lists use Arity](project_fieldvalue_arity_homogeneous_lists.md) — `#481`: `Arity<T>` on each kind; no `case list`; scalar deprecations only; response `*_LIST`
- [Docs live in the DocC catalog](project_docs_live_in_docc.md) — top-level `docs/` removed 2026-09-08; prose guides, the talk article, and retrospectives are DocC articles; verify with the symbol-graph + `docc convert` recipe
- [Encrypted fields ADP probe](encrypted-fields-adp-probe.md) — ADP test account exists (2026-09-14); characterize #392 with `mistdemo probe-encrypted`, not test-private
- [Use xcrun for Swift](reference_use_xcrun_for_swift.md) — the swiftly-managed `swift` crashes swift-frontend here; `xcrun swift build/test` works and also fixes MistDemo's 6.4 pin
- [Lint needs mise trust](reference_lint_needs_mise_trust.md) — an untrusted `mise.toml` silently downgrades SwiftLint and skips Periphery, inventing phantom findings
- [Android emulator flake](reference_android_emulator_flake.md) — an Android job that fails with `adb ... TCP port 5554` after emitting the test modules is a flake; re-run, don't edit source
- [Management API request format](reference_management_api_request_format.md) — schema export is `api.icloud.apple.com/v1/database/teams/…/schema/export` with `X-Apple-CloudKit-Management-Token`; from CKTool JS 1.3.2, live-verified 2026-11-24; `message` codes are kebab-case, unknown container is 403 (#135)
- [Examples: SwoopMistKit, no CelestraCloud](project_examples_swoopmistkit.md) — 2026-11-24: `Examples/BushelCloud` → `Examples/SwoopMistKit` (repo renamed; package still BushelCloud); `Examples/CelestraCloud` removed
- [Change tracking is custom-zone only](project_change_tracking_custom_zones_only.md) — changes/zone and records/changes reject _defaultZone; confirmed 2026-11-24
- [Web-auth token is paired with its API token](reference_web_auth_token_paired_with_api_token.md) — fresh tokens + stale `CLOUDKIT_API_TOKEN` secret still 421; refresh the pair together (2026-11-25)
- [`.agents/` is canonical; `.claude` symlinks to `.agents`](project_agents_dir_canonical_claude_symlink.md) — mirrors `CLAUDE.md -> AGENTS.md`; keeps skills, docs, memory, and hooks unified in one tree
