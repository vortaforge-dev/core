#!/usr/bin/env bash
# Apply changes from a past commit or fetched remote ref to the current
# working tree without switching branches or changing commit history.
#
# Usage:
#   bash scripts/ops/fetch.sh --commit <commit>
#   bash scripts/ops/fetch.sh --commit <base>..<target> --apply
#   bash scripts/ops/fetch.sh --incoming <remote> <ref> --apply
#
# By default the script only checks whether the patch applies. Pass --apply
# to update working-tree files. It does not stage, commit, or push changes.
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  fetch.sh [--check|--apply] --commit <commit-or-range>
  fetch.sh [--check|--apply] --incoming <remote> <ref>

Examples:
  bash scripts/ops/fetch.sh --commit 0123456
  bash scripts/ops/fetch.sh --commit 0123456..abcdef0 --apply
  bash scripts/ops/fetch.sh --incoming origin main --apply

The default is --check. --apply modifies working-tree files only; it does not
switch branches, stage changes, create commits, or push to a remote.
USAGE
}

die() {
  printf '[fetch] ERROR: %s\n' "$*" >&2
  exit 1
}

mode=check
source_kind=""
revision=""
remote=""
remote_ref=""

while (($#)); do
  case "$1" in
    --check)
      mode=check
      shift
      ;;
    --apply)
      mode=apply
      shift
      ;;
    --commit)
      (($# >= 2)) || die "--commit requires a commit or range"
      [[ -z "$source_kind" ]] || die "choose either --commit or --incoming"
      source_kind=commit
      revision=$2
      shift 2
      ;;
    --incoming)
      (($# >= 3)) || die "--incoming requires a remote and ref"
      [[ -z "$source_kind" ]] || die "choose either --commit or --incoming"
      source_kind=incoming
      remote=$2
      remote_ref=$3
      shift 3
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "unknown argument: $1 (use --help)"
      ;;
  esac
done

[[ -n "$source_kind" ]] || die "specify --commit or --incoming"

repo_root="$(git rev-parse --show-toplevel 2>/dev/null)" \
  || die "run this script inside a Git working tree"
cd "$repo_root"

resolve_commit() {
  local value="$1"
  [[ "$value" != -* ]] || die "revision must not start with '-': $value"
  git rev-parse --verify --end-of-options "${value}^{commit}" 2>/dev/null \
    || die "not a commit: $value"
}

base=""
target=""
if [[ "$source_kind" == incoming ]]; then
  [[ "$remote" != -* && "$remote_ref" != -* ]] \
    || die "remote and ref must not start with '-'"
  git remote get-url "$remote" >/dev/null 2>&1 \
    || die "unknown Git remote: $remote"
  if [[ "$remote_ref" == refs/* ]]; then
    git check-ref-format "$remote_ref" || die "invalid remote ref: $remote_ref"
  else
    git check-ref-format --branch "$remote_ref" >/dev/null \
      || die "invalid remote branch: $remote_ref"
  fi

  printf '[fetch] fetching %s %s\n' "$remote" "$remote_ref"
  git fetch --no-tags "$remote" "$remote_ref"
  target="$(resolve_commit FETCH_HEAD)"
  base="$(resolve_commit HEAD)"
  git merge-base --is-ancestor "$base" "$target" \
    || die "fetched ref is not a descendant of HEAD; refusing a divergent patch"
else
  if [[ "$revision" == *"..."* ]]; then
    die "three-dot ranges are not supported; use <base>..<target>"
  elif [[ "$revision" == *".."* ]]; then
    [[ "$revision" =~ ^(.+)\.\.(.+)$ ]] \
      || die "range must have the form <base>..<target>"
    base_ref="${BASH_REMATCH[1]}"
    target_ref="${BASH_REMATCH[2]}"
    base="$(resolve_commit "$base_ref")"
    target="$(resolve_commit "$target_ref")"
    git merge-base --is-ancestor "$base" "$target" \
      || die "range base is not an ancestor of its target"
  else
    target="$(resolve_commit "$revision")"
    read -r -a parents <<<"$(git rev-list --parents -n 1 "$target")"
    case "${#parents[@]}" in
      1)
        base=""
        ;;
      2)
        base="${parents[1]}"
        ;;
      *)
        die "merge commits need an explicit <base>..<target> range"
        ;;
    esac
  fi
fi

patch_file="$(mktemp "${TMPDIR:-/tmp}/fetch-patch.XXXXXX")"
trap 'rm -f -- "$patch_file"' EXIT

if [[ -z "$base" ]]; then
  git diff-tree --root --binary --full-index --no-ext-diff --no-textconv \
    --no-commit-id -p "$target" >"$patch_file"
else
  git diff --binary --full-index --no-ext-diff --no-textconv --no-renames \
    "$base" "$target" >"$patch_file"
fi

if [[ ! -s "$patch_file" ]]; then
  printf '[fetch] no tracked changes to apply\n'
  exit 0
fi

if ! git apply --check --binary "$patch_file" 2>/dev/null; then
  if git apply --reverse --check --binary "$patch_file" 2>/dev/null; then
    printf '[fetch] changes from %s are already present\n' "$target"
    exit 0
  fi
  die "patch does not apply cleanly; working-tree files were not changed"
fi

if [[ "$mode" == apply ]]; then
  git apply --binary "$patch_file"
  printf '[fetch] applied changes from %s\n' "$target"
else
  printf '[fetch] patch applies cleanly; rerun with --apply to modify files\n'
fi
