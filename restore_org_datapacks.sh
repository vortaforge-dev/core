#!/usr/bin/env bash
# restore_org_datapacks.sh
# 1) core PR title/body günceller (gh ile)
# 2) vortaforge-dev org depolarını tarar; datapack yasak/kill-switch/blocker
#    kalıntılarını tespit eder ve (isteğe bağlı) temizler.
#
# Kullanım (Codespace / gh auth'lu ortam):
#   bash restore_org_datapacks.sh                  # tarama + PR önerisi
#   bash restore_org_datapacks.sh --apply          # tarama + güvenli temizlik commit'e hazır patch
#   bash restore_org_datapacks.sh --pr-only        # sadece PR title/body
#   bash restore_org_datapacks.sh --org OTHER_ORG  # org değiştir
#   bash restore_org_datapacks.sh --repo owner/name # tek repo
#
# Kural: Ağır iş /tmp üzerinde. Uzak remote'a force push yok.
set -euo pipefail

ORG="${ORG:-vortaforge-dev}"
CORE_REPO="${CORE_REPO:-vortaforge-dev/core}"
APPLY=0
PR_ONLY=0
SINGLE_REPO=""
WORKDIR="${WORKDIR:-/tmp/vf-org-restore}"
TS="$(date -u +%Y%m%dT%H%M%SZ)"
LOG="$WORKDIR/run_${TS}.log"

# PR metni (restore commit ile uyumlu)
PR_TITLE="restore: re-enable datapack programme and restore live tooling"
PR_BODY="$(cat <<'EOF'
## Summary
Re-enables the datapack programme in `vortaforge-dev/core` and restores live tooling that had been archived behind the kill-switch.

## Changes
- Close datapack kill-switch (`datapacks.disabled.json` → `enabled: true`, clear denylist, drop marker)
- Restore live trees from `archived/`:
  - `packs/*`, `packs/merge-manifest.json`
  - `scripts/dpgen`, `scripts/datapack_lint`, `scripts/lint_datapacks.sh`, `scripts/ward_*`
  - `mods/datapack-blocker`, `examples/template-datapack`
  - `.github/workflows/ward.yml`
- Remove `#datapacks-retired` banner and retirement copy from `index.html`
- Re-apply packaging/validation Gradle tasks via `archived/build/*.gradle`
- Detach EOL datapack surface (`test_eol_*.py` → `*.eol-detached`)
- Clean live-tree “retired / hard-disabled / kill-switch engaged” references (archived history kept)
- Remove `.devcontainer/devcontainer.json` (still referenced datapack-blocker paths that do not belong in the live tree)

## Notes
- Historical material under `archived/` is retained for audit.
- After merge: `./gradlew checkDatapackSwitch checkPacks` and `python3 scripts/repo/datapacks_disable.py verify`.
EOF
)"

usage() {
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --apply) APPLY=1; shift ;;
    --pr-only) PR_ONLY=1; shift ;;
    --org) ORG="$2"; shift 2 ;;
    --repo) SINGLE_REPO="$2"; shift 2 ;;
    --core) CORE_REPO="$2"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "Unknown arg: $1" >&2; usage ;;
  esac
done

mkdir -p "$WORKDIR"
exec > >(tee -a "$LOG") 2>&1

echo "== restore_org_datapacks @ $TS =="
echo "ORG=$ORG CORE_REPO=$CORE_REPO APPLY=$APPLY PR_ONLY=$PR_ONLY WORKDIR=$WORKDIR"
echo "LOG=$LOG"

need_gh() {
  command -v gh >/dev/null || { echo "FATAL: gh not found"; exit 1; }
  gh auth status >/dev/null 2>&1 || { echo "FATAL: gh not authenticated (run: gh auth login)"; exit 1; }
}

# ---------------------------------------------------------------------------
# 1) PR title + body
# ---------------------------------------------------------------------------
update_core_pr() {
  echo
  echo "[1] Updating PR title/body for $CORE_REPO ..."
  local num
  num="$(gh pr list --repo "$CORE_REPO" --state open --json number,title,headRefName \
    --jq '.[0].number // empty' 2>/dev/null || true)"
  if [[ -z "$num" ]]; then
    # fallback: latest PR on default branch head if only one open elsewhere
    num="$(gh pr list --repo "$CORE_REPO" --state open --limit 5 --json number,title \
      --jq '.[0].number // empty' 2>/dev/null || true)"
  fi
  if [[ -z "$num" ]]; then
    echo "  No open PR found on $CORE_REPO"
    echo "  Create one first, e.g.:"
    echo "    gh pr create --repo $CORE_REPO --title \"$PR_TITLE\" --body-file - <<'EOF'"
    echo "$PR_BODY"
    echo "EOF"
    return 0
  fi
  echo "  PR #$num"
  gh pr edit "$num" --repo "$CORE_REPO" --title "$PR_TITLE" --body "$PR_BODY"
  echo "  Updated: $(gh pr view "$num" --repo "$CORE_REPO" --json url --jq .url)"
}

# ---------------------------------------------------------------------------
# 2) Pattern scan helpers
# ---------------------------------------------------------------------------
# Patterns that indicate datapack ban / kill-switch / blocker remnants
PATTERNS=(
  'datapacks\.disabled'
  'datapack.?kill.?switch'
  'kill.?switch.*datapack'
  'datapacks?\s+are\s+retired'
  'datapack programme is retired'
  'DATAPACKS ARE DISABLED'
  'hard-disabled'
  'datapacks-retired'
  'archived/datapacks\.disabled'
  'checkDatapackSwitch'
  'datapack-blocker'
  'datapacks_disable\.py'
  'denylist.*packs/\*\*'
  '"enabled":\s*false'
  'EOL.*datapack|datapack.*EOL'
  'test_eol_'
  'eol-kit'
)

rg_count() {
  local root="$1" pattern="$2" counts status
  shift 2
  if counts="$(rg -c -i --hidden "$@" "$pattern" "$root" 2>/dev/null)"; then
    awk -F: '{s+=$2} END{print s+0}' <<<"$counts"
  else
    status=$?
    if [[ "$status" -eq 1 ]]; then
      echo 0
    else
      return "$status"
    fi
  fi
}

scan_repo_tree() {
  local root="$1"
  local hits=0
  local f
  # Prefer ripgrep if present
  if command -v rg >/dev/null; then
    local pat
    pat="$(IFS='|'; echo "${PATTERNS[*]}")"
    # exclude archived history and binary noise
    rg -n -i --hidden \
      -g '!.git' -g '!archived/**' -g '!node_modules/**' -g '!*.min.js' \
      -g '!*.jar' -g '!*.zip' -g '!**/*.png' -g '!**/*.webp' \
      "$pat" "$root" 2>/dev/null | head -200 || true
    hits="$(rg_count "$root" "$pat" \
      -g '!.git' -g '!archived/**' -g '!node_modules/**')"
  else
    # grep fallback
    while IFS= read -r -d '' f; do
      if grep -Eiq "$(IFS='|'; echo "${PATTERNS[*]}")" "$f" 2>/dev/null; then
        grep -Eni "$(IFS='|'; echo "${PATTERNS[*]}")" "$f" 2>/dev/null | head -5 | sed "s|^|$f:|"
        hits=$((hits + 1))
      fi
    done < <(find "$root" -type f \
      \( -name '*.md' -o -name '*.json' -o -name '*.yml' -o -name '*.yaml' \
         -o -name '*.gradle' -o -name '*.py' -o -name '*.sh' -o -name '*.html' \
         -o -name '*.js' -o -name '*.ts' -o -name 'devcontainer.json' \) \
      ! -path '*/.git/*' ! -path '*/archived/*' ! -path '*/node_modules/*' -print0 2>/dev/null)
  fi
  echo "$hits"
}

# Safe in-place clean for a checked-out tree (mirrors restore_datapacks.sh spirit)
clean_tree() {
  local root="$1"
  echo "  [--apply] cleaning live-tree ban/blocker wording in $root"

  # 1) Switch file if present: force enabled=true + empty denylist
  if [[ -f "$root/datapacks.disabled.json" ]]; then
    python3 - << PY
import json
from pathlib import Path
from datetime import datetime, timezone
p = Path("$root") / "datapacks.disabled.json"
data = json.loads(p.read_text(encoding="utf-8"))
data["enabled"] = True
data["denylist"] = []
data["allowlist"] = []
data["enabled_on"] = datetime.now(timezone.utc).strftime("%Y-%m-%d")
data["enabled_reason"] = "Org-wide restore: kill-switch closed by restore_org_datapacks.sh"
data["enabled_by"] = "restore_org_datapacks.sh"
p.write_text(json.dumps(data, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
print("    datapacks.disabled.json -> enabled=true")
PY
  fi

  # 2) Marker
  if [[ -e "$root/archived/datapacks.disabled" ]]; then
    mv "$root/archived/datapacks.disabled" "$root/archived/datapacks.disabled.restored-away.${TS}"
    echo "    moved archived/datapacks.disabled"
  fi

  # 3) Text replacements in live docs/code (not archived/)
  python3 - << PY
from pathlib import Path
import re
root = Path("$root")
skip = {"archived", "node_modules", ".git"}
patterns = [
    (re.compile(r"\bdatapacks?\s+are\s+retired\b", re.I), "datapacks are restored"),
    (re.compile(r"\bdatapack programme is retired\b", re.I), "datapack programme is restored"),
    (re.compile(r"\bhard-disabled\b", re.I), "re-enabled"),
    (re.compile(r"\bkill.?switch\s+engaged\b", re.I), "kill-switch closed"),
    (re.compile(r"DATAPACKS ARE DISABLED IN THIS REPOSITORY[^\n]*", re.I),
     "DATAPACKS RESTORED (kill-switch closed by restore_org_datapacks.sh)"),
]
exts = {".md", ".json", ".yml", ".yaml", ".gradle", ".py", ".sh", ".html", ".js", ".ts"}
n = 0
for f in root.rglob("*"):
    if not f.is_file() or f.suffix.lower() not in exts:
        continue
    if any(p in f.parts for p in skip):
        continue
    if f.name == "datapacks.disabled.json":
        continue
    try:
        t = f.read_text(encoding="utf-8")
    except Exception:
        continue
    orig = t
    for rx, rep in patterns:
        t = rx.sub(rep, t)
    # strip retirement banner blocks if present
    t2 = re.sub(
        r'\s*<div[^>]*id="datapacks-retired"[^>]*>.*?</div>\s*',
        "\n", t, count=1, flags=re.DOTALL | re.I,
    )
    t = t2
    if t != orig:
        f.write_text(t, encoding="utf-8")
        n += 1
        print(f"    cleaned: {f.relative_to(root)}")
print(f"    files cleaned: {n}")
PY

  # 4) Detach obvious blocker-only paths that are empty stubs (do not delete history)
  for rel in \
    ".devcontainer/devcontainer.json" \
    "mods/datapack-blocker" \
    "scripts/repo/datapacks_disable.py"
  do
    # only note; do not auto-delete foreign repos' blockers without explicit policy
    if [[ -e "$root/$rel" ]]; then
      echo "    note: present $rel (review manually — core restore may have removed .devcontainer)"
    fi
  done
}

# ---------------------------------------------------------------------------
# 3) Org / repo scan
# ---------------------------------------------------------------------------
scan_org() {
  echo
  echo "[2] Scanning repos under $ORG for datapack ban/blocker remnants ..."
  local repos=()
  if [[ -n "$SINGLE_REPO" ]]; then
    repos=("$SINGLE_REPO")
  else
    mapfile -t repos < <(gh repo list "$ORG" --limit 200 --json nameWithOwner,isArchived \
      --jq '.[] | select(.isArchived|not) | .nameWithOwner')
  fi
  echo "  repos: ${#repos[@]}"

  local report="$WORKDIR/scan_report_${TS}.md"
  {
    echo "# Datapack ban/blocker remnant scan — $TS"
    echo
    echo "Org: \`$ORG\`  Apply: \`$APPLY\`"
    echo
  } > "$report"

  local r clone
  for r in "${repos[@]}"; do
    echo
    echo "---- $r ----"
    clone="$WORKDIR/clones/${r//\//__}"
    mkdir -p "$(dirname "$clone")"
    if [[ -d "$clone/.git" ]]; then
      git -C "$clone" fetch --depth=1 origin 2>/dev/null || true
      git -C "$clone" reset --hard "origin/$(gh repo view "$r" --json defaultBranchRef --jq .defaultBranchRef.name)" 2>/dev/null \
        || git -C "$clone" pull --ff-only 2>/dev/null || true
    else
      gh repo clone "$r" "$clone" -- --depth 1 2>&1 | tail -3
    fi
    if [[ ! -d "$clone/.git" ]]; then
      echo "  clone failed, skip"
      echo "## $r" >> "$report"
      echo "clone failed" >> "$report"
      continue
    fi

    echo "  scan:"
    local out hits
    out="$(scan_repo_tree "$clone" || true)"
    # last line of scan_repo_tree is hit count when using the function carefully;
    # recompute simply:
    if command -v rg >/dev/null; then
      hits="$(rg_count "$clone" "$(IFS='|'; echo "${PATTERNS[*]}")" \
        -g '!.git' -g '!archived/**' -g '!node_modules/**')"
    else
      hits=0
    fi
    echo "$out" | head -40
    echo "  hit_lines≈$hits"
    {
      echo "## $r"
      echo
      echo "Approx matching lines (live tree, excl. archived/): **$hits**"
      echo
      if [[ "$hits" != "0" ]]; then
        echo '```'
        echo "$out" | head -80
        echo '```'
      else
        echo "_clean_"
      fi
      echo
    } >> "$report"

    if [[ "$APPLY" == "1" && "$hits" != "0" ]]; then
      clean_tree "$clone"
      # Stage a branch tip for human review (no push)
      git -C "$clone" checkout -B "chore/restore-datapack-surface-${TS}" 2>/dev/null || true
      git -C "$clone" add -A
      if git -C "$clone" diff --cached --quiet; then
        echo "  no staged changes after clean"
      else
        git -C "$clone" -c user.email="restore@local" -c user.name="restore_org_datapacks" \
          commit -m "chore: clear datapack ban/blocker remnants (org restore)" || true
        echo "  local commit on chore/restore-datapack-surface-${TS} (not pushed)"
        echo "  review: $clone"
        echo "  push when ready: git -C $clone push -u origin HEAD && gh pr create --repo $r --fill"
      fi
    fi
  done

  echo
  echo "Report: $report"
}

# ---------------------------------------------------------------------------
main() {
  need_gh
  update_core_pr
  if [[ "$PR_ONLY" == "1" ]]; then
    echo "PR-only mode; done."
    return 0
  fi
  scan_org
  echo
  echo "== DONE =="
  echo "Log: $LOG"
  echo "Clones: $WORKDIR/clones"
  echo "If --apply was set, review local commits under clones/ then push + open PRs manually."
}

main
