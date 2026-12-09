#!/usr/bin/env bash
set -euo pipefail

# Provision labels and GitHub issues for the MistKit cross-platform roadmap.
# Defaults to --dry-run (prints exact gh commands without modifying GitHub).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISSUES_DIR="${SCRIPT_DIR}/issues"

REPO="brightdigit/MistKit"
PHASE="all"
APPLY=0
SKIP_LABELS=0

usage() {
  cat <<'EOF'
Usage: create-issues.sh [options]

Options:
  --apply              Execute gh commands (default is dry-run)
  --phase <PHASE>      Filter by phase: 1, 2, 3a, 3b, 4, or all (default: all)
  --repo <OWNER/REPO>  Target GitHub repository (default: brightdigit/MistKit)
  --skip-labels        Skip creating/ensuring cross-platform labels
  -h, --help           Show this help message

Examples:
  ./.agents/docs/cross-platform/create-issues.sh
  ./.agents/docs/cross-platform/create-issues.sh --phase 1
  ./.agents/docs/cross-platform/create-issues.sh --phase 1 --apply
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --apply)
      APPLY=1
      shift
      ;;
    --phase)
      PHASE="$(printf '%s' "${2:-}" | tr '[:upper:]' '[:lower:]')"
      shift 2
      ;;
    --repo)
      REPO="${2:-}"
      shift 2
      ;;
    --skip-labels)
      SKIP_LABELS=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

case "$PHASE" in
  all|1|2|3a|3b|4) ;;
  *)
    echo "Invalid --phase '$PHASE' (expected: all, 1, 2, 3a, 3b, 4)" >&2
    exit 2
    ;;
esac

if [[ "$APPLY" -eq 1 ]] && ! command -v gh >/dev/null 2>&1; then
  echo "Error: gh CLI is required for --apply" >&2
  exit 1
fi

run_cmd() {
  if [[ "$APPLY" -eq 1 ]]; then
    "$@"
  else
    printf '[dry-run]'
    for arg in "$@"; do
      printf ' %q' "$arg"
    done
    printf '\n'
  fi
}

ensure_labels() {
  echo "==> Ensuring cross-platform labels on ${REPO}"
  local labels=(
    "platform:android|3DDC84|Android / Kotlin / NDK support"
    "platform:windows|0078D4|Windows / .NET / C++20 support"
    "ffi|5319E7|C-ABI (MistKitFFI) and native language bindings"
    "packaging|FBCA04|Native artifact packaging (.aar, .nupkg, SDK .zip, vcpkg)"
    "ci|0E8A16|GitHub Actions workflows and CI infrastructure"
    "release|D93F0B|Release automation and package registry publishing"
    "examples|1D76DB|Sample and reference applications"
  )
  local entry name color desc
  for entry in "${labels[@]}"; do
    IFS='|' read -r name color desc <<< "$entry"
    run_cmd gh label create "$name" --repo "$REPO" --color "$color" --description "$desc" --force
  done
}

issue_exists_by_title() {
  local title="$1"
  local existing
  existing="$(gh issue list --repo "$REPO" --state all --search "$title in:title" --json title --jq ".[] | select(.title == \"$title\") | .title" || true)"
  [[ -n "$existing" ]]
}

create_issue() {
  local spec_phase="$1"
  local title="$2"
  local labels="$3"
  local body_file="${ISSUES_DIR}/$4"

  if [[ "$PHASE" != "all" && "$PHASE" != "$spec_phase" ]]; then
    return 0
  fi

  if [[ ! -f "$body_file" ]]; then
    echo "Error: missing spec file: $body_file" >&2
    exit 1
  fi

  if [[ "$APPLY" -eq 1 ]] && issue_exists_by_title "$title"; then
    echo "[skip] Issue already exists: $title"
    return 0
  fi

  run_cmd gh issue create \
    --repo "$REPO" \
    --title "$title" \
    --label "$labels" \
    --body-file "$body_file"
}

update_existing_issue() {
  local spec_phase="$1"
  local issue_num="$2"
  local labels="$3"
  local body_file="${ISSUES_DIR}/$4"

  if [[ "$PHASE" != "all" && "$PHASE" != "$spec_phase" ]]; then
    return 0
  fi

  if [[ ! -f "$body_file" ]]; then
    echo "Error: missing spec file: $body_file" >&2
    exit 1
  fi

  run_cmd gh issue edit "$issue_num" --repo "$REPO" --add-label "$labels"
  run_cmd gh issue comment "$issue_num" --repo "$REPO" --body-file "$body_file"
}

if [[ "$APPLY" -eq 0 ]]; then
  echo "Mode: DRY-RUN (pass --apply to execute against ${REPO})"
else
  echo "Mode: APPLY (writing to ${REPO})"
fi
echo "Phase filter: ${PHASE}"
echo ""

if [[ "$SKIP_LABELS" -eq 0 ]]; then
  ensure_labels
  echo ""
fi

echo "==> Processing issue specs"

# Phase 1
update_existing_issue "1" "488" "platform:windows,ci,testing" \
  "MK-101-split-mistkit-tests-windows-swift-62.md"

if [[ "$PHASE" == "all" || "$PHASE" == "1" ]]; then
  echo "[skip] MK-102 (#489) already shipped in v1.0.0-beta.6 — verify mistdemo coverage and close #489 manually."
fi

create_issue "1" \
  "[MK-103] Decouple CDN asset HTTP execution via AssetTransport & add Android CA store bootstrap" \
  "platform:android,library-api,enhancement" \
  "MK-103-asset-transport-and-android-ca.md"

update_existing_issue "1" "456" "platform:android,ci" \
  "MK-104-android-api-floor-and-live-e2e-ci.md"
update_existing_issue "1" "457" "platform:windows,ci" \
  "MK-104-android-api-floor-and-live-e2e-ci.md"

# Phase 2
create_issue "2" \
  "[MK-201] Introduce CMistKitFFI and MistKitFFI dynamic C-ABI targets without unsafeFlags" \
  "ffi,architecture" \
  "MK-201-mistkit-ffi-c-abi-targets.md"

create_issue "2" \
  "[MK-202] Build mistkit-android Kotlin library (JNI bridge, Coroutines/Flow, OkHttp, Keystore)" \
  "platform:android,ffi,enhancement" \
  "MK-202-mistkit-android-kotlin-library.md"

create_issue "2" \
  "[MK-203] Build BrightDigit.MistKit .NET 8+ library (LibraryImport, NativeAOT, DPAPI/PasswordVault, C++20 header)" \
  "platform:windows,ffi,enhancement" \
  "MK-203-brightdigit-mistkit-dotnet-cpp.md"

# Phase 3A
create_issue "3a" \
  "[MK-301] Create Android standalone .aar and offline m2repo.zip packaging & runtime verification scripts" \
  "platform:android,packaging,ci" \
  "MK-301-android-aar-m2repo-packaging.md"

create_issue "3a" \
  "[MK-302] Create Windows .nupkg and standalone C/C++ SDK .zip (win-x64, win-arm64) packaging scripts" \
  "platform:windows,packaging,ci" \
  "MK-302-windows-nupkg-cpp-sdk-packaging.md"

create_issue "3a" \
  "[MK-303] Add native-artifacts.yml PR smoke-test workflow & automated GitHub Release asset uploader" \
  "ci,release,packaging" \
  "MK-303-native-artifacts-ci-and-release.md"

# Phase 3B
create_issue "3b" \
  "[MK-304] Promote & GPG-sign Android artifacts to Maven Central (com.brightdigit:mistkit-android)" \
  "platform:android,release,packaging" \
  "MK-304-publish-maven-central.md"

create_issue "3b" \
  "[MK-305] Sign & publish BrightDigit.MistKit .nupkg to NuGet.org (and GitHub Packages pre-release feed)" \
  "platform:windows,release,packaging" \
  "MK-305-publish-nuget-and-github-packages.md"

create_issue "3b" \
  "[MK-306] Create vcpkg port (mistkit) & automate release SHA-512 version-bump PRs" \
  "platform:windows,release,packaging" \
  "MK-306-vcpkg-port-and-automation.md"

# Phase 4
create_issue "4" \
  "[MK-401] Build Examples/MistDemoAndroid reference app (Kotlin, Jetpack Compose, Custom Tabs, Keystore)" \
  "platform:android,examples" \
  "MK-401-example-mistdemo-android.md"

create_issue "4" \
  "[MK-402] Build Examples/MistDemoWindows reference app (WinUI 3 C# .NET 8 + C++20 CLI sample)" \
  "platform:windows,examples" \
  "MK-402-example-mistdemo-windows.md"

create_issue "4" \
  "[MK-403] Author multi-platform developer docs (DocC, Dokka, NuGet/DocFX, OAuth callbacks & ADP guide)" \
  "documentation,platform:android,platform:windows" \
  "MK-403-multiplatform-developer-docs.md"
