#!/usr/bin/env bash
# strip_datapack_eol.sh
# Datapack içindeki VortaForge EOL katmanını kaldırır:
#   - data/vf_eol_<id>/ namespace ağacı (load/tick/notice/cleanup/...)
#   - vortaforge-eol.json manifest
#   - minecraft load/tick tag'lerindeki vf_eol_*:… girdileri
#   - mcfunction'lardaki EOL entry guard satırları
#   - kalan vf_eol_* referanslarını raporlar
#
# Kullanım:
#   bash strip_datapack_eol.sh /path/to/pack_or_packs_root
#   bash strip_datapack_eol.sh --dry-run packs/
#   bash strip_datapack_eol.sh --zip-out /tmp/cleaned archived/eol-candidates/*.zip
#   bash strip_datapack_eol.sh --apply packs/
#
# Varsayılan: --apply (yerinde yazar). --dry-run sadece raporlar.
# ZIP verilirse geçici dizinde açar, temizler, --zip-out ile yazar (yoksa yanına .noeol.zip).
set -euo pipefail

DRY_RUN=0
ZIP_OUT=""
TARGETS=()

usage() {
  sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --apply) DRY_RUN=0; shift ;;
    --zip-out) ZIP_OUT="$2"; shift 2 ;;
    -h|--help) usage ;;
    *) TARGETS+=("$1"); shift ;;
  esac
done

if [[ ${#TARGETS[@]} -eq 0 ]]; then
  echo "FATAL: en az bir pack dizini veya .zip verin" >&2
  usage
fi

TS="$(date -u +%Y%m%dT%H%M%SZ)"
WORKDIR="${WORKDIR:-/tmp/strip_eol_${TS}}"
mkdir -p "$WORKDIR"
LOG="$WORKDIR/strip_eol.log"
exec > >(tee -a "$LOG") 2>&1

echo "== strip_datapack_eol @ $TS =="
echo "DRY_RUN=$DRY_RUN WORKDIR=$WORKDIR"
echo "TARGETS: ${TARGETS[*]}"

# Python helpers written once, invoked with args (avoids set -e + heredoc exit codes)
HELPERS="$WORKDIR/eol_helpers.py"
cat > "$HELPERS" << 'PY'
#!/usr/bin/env python3
"""Helpers for strip_datapack_eol.sh — edit tags and strip mcfunction guards."""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path


def edit_tag(path: Path, dry: bool) -> int:
    """Return 1 if edited, 0 otherwise."""
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except Exception as e:
        print(f"  tag skip (unreadable): {path}: {e}")
        return 0
    values = data.get("values")
    if not isinstance(values, list):
        return 0

    def is_eol_entry(v) -> bool:
        if isinstance(v, str):
            s = v
        elif isinstance(v, dict):
            s = v.get("id") or ""
        else:
            return False
        if not isinstance(s, str):
            return False
        return s.startswith("vf_eol_") or "/vf_eol_" in s or s.startswith("#vf_eol_")

    new_values = [v for v in values if not is_eol_entry(v)]
    if new_values == values:
        return 0
    print(f"  tag edit: {path}  ({len(values)} -> {len(new_values)} values)")
    if not dry:
        data["values"] = new_values
        path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return 1


def strip_fn(path: Path, dry: bool) -> int:
    """Return 1 if edited, 0 otherwise."""
    try:
        text = path.read_text(encoding="utf-8")
    except Exception:
        return 0
    orig = text
    text = re.sub(
        r"(?m)^# EOL entry guard; see vortaforge-eol\.json\s*\n"
        r"(?:execute unless data storage vf_eol_[0-9a-fA-F]+:lifecycle \{phase:1\} run return 0\s*\n)?",
        "",
        text,
    )
    text = re.sub(
        r"(?m)^execute unless data storage vf_eol_[0-9a-fA-F]+:lifecycle \{phase:1\} run return 0\s*\n",
        "",
        text,
    )
    text, _ = re.subn(
        r"(?m)^execute .*run function vf_eol_[0-9a-fA-F]+:\S+\s*\n|^function vf_eol_[0-9a-fA-F]+:\S+\s*\n",
        "",
        text,
    )
    if text == orig:
        return 0
    print(f"  strip guards: {path}")
    if not dry:
        path.write_text(text, encoding="utf-8")
    return 1


def main() -> None:
    if len(sys.argv) < 4:
        print("usage: eol_helpers.py <edit_tag|strip_fn> <path> <0|1 dry>", file=sys.stderr)
        sys.exit(2)
    cmd, path_s, dry_s = sys.argv[1], sys.argv[2], sys.argv[3]
    path = Path(path_s)
    dry = dry_s == "1"
    if cmd == "edit_tag":
        sys.exit(0 if edit_tag(path, dry) else 0)  # always 0 for set -e; count via stdout
    if cmd == "strip_fn":
        n = strip_fn(path, dry)
        # print machine marker for bash counting
        if n:
            print("__EDITED__")
        sys.exit(0)
    if cmd == "edit_tag_count":
        n = edit_tag(path, dry)
        if n:
            print("__EDITED__")
        sys.exit(0)
    print(f"unknown cmd: {cmd}", file=sys.stderr)
    sys.exit(2)


if __name__ == "__main__":
    main()
PY

clean_pack_root() {
  local root="$1"
  local label="${2:-$root}"
  echo
  echo "---- pack: $label ----"
  echo "  root=$root"

  if [[ ! -d "$root" ]]; then
    echo "  SKIP: not a directory"
    return 0
  fi

  local removed_ns=0 removed_manifest=0 stripped_fns=0 tag_edits=0

  # 1) Remove vf_eol_* namespace trees
  if [[ -d "$root/data" ]]; then
    local ns
    for ns in "$root"/data/vf_eol_*; do
      [[ -e "$ns" ]] || continue
      echo "  remove namespace: data/$(basename "$ns")"
      if [[ "$DRY_RUN" -eq 0 ]]; then
        rm -rf "$ns"
      fi
      removed_ns=$((removed_ns + 1))
    done
  fi

  # 2) Remove EOL manifests
  local mf
  while IFS= read -r -d '' mf; do
    echo "  remove manifest: ${mf#$root/}"
    if [[ "$DRY_RUN" -eq 0 ]]; then
      rm -f "$mf"
    fi
    removed_manifest=$((removed_manifest + 1))
  done < <(find "$root" -type f \( -name 'vortaforge-eol.json' -o -name 'vf-eol.json' -o -name 'eol-manifest.json' \) -print0 2>/dev/null)

  # 3) Edit function tags
  local tag out
  while IFS= read -r -d '' tag; do
    out="$(python3 "$HELPERS" edit_tag_count "$tag" "$DRY_RUN" || true)"
    if [[ "$out" == *__EDITED__* ]]; then
      tag_edits=$((tag_edits + 1))
    fi
  done < <(find "$root" -type f \( -path '*/tags/function/*.json' -o -path '*/tags/functions/*.json' \) -print0 2>/dev/null)

  # 4) Strip mcfunction guards
  local fn
  while IFS= read -r -d '' fn; do
    out="$(python3 "$HELPERS" strip_fn "$fn" "$DRY_RUN" || true)"
    if [[ "$out" == *__EDITED__* ]]; then
      stripped_fns=$((stripped_fns + 1))
    fi
  done < <(find "$root" -type f -name '*.mcfunction' -print0 2>/dev/null)

  # 5) Residual report
  local residuals
  residuals="$(grep -RInE 'vf_eol_|vortaforge-eol|vfE[0-9a-fA-F]{6,}' "$root" \
    --include='*.mcfunction' --include='*.json' --include='*.mcmeta' \
    2>/dev/null | head -30 || true)"
  if [[ -n "$residuals" ]]; then
    echo "  residual references (review):"
    echo "$residuals" | sed 's/^/    /'
  else
    echo "  residual references: none"
  fi

  echo "  summary: ns=$removed_ns manifest=$removed_manifest tags=$tag_edits fns=$stripped_fns"
}

is_pack_root() {
  local d="$1"
  [[ -f "$d/pack.mcmeta" ]] || [[ -d "$d/data" ]]
}

process_dir() {
  local d="$1"
  if is_pack_root "$d"; then
    clean_pack_root "$d" "$d"
    return
  fi
  local child found=0
  for child in "$d"/*; do
    [[ -d "$child" ]] || continue
    if is_pack_root "$child"; then
      found=1
      clean_pack_root "$child" "$child"
    fi
  done
  if [[ $found -eq 0 ]]; then
    local meta
    while IFS= read -r -d '' meta; do
      clean_pack_root "$(dirname "$meta")" "$(dirname "$meta")"
      found=1
    done < <(find "$d" -type f -name 'pack.mcmeta' -print0 2>/dev/null)
  fi
  if [[ $found -eq 0 ]]; then
    echo "  no pack roots under $d"
  fi
}

process_zip() {
  local zip="$1"
  echo
  echo "==== zip: $zip ===="
  local base extract out
  base="$(basename "$zip" .zip)"
  extract="$WORKDIR/extract_${base}"
  rm -rf "$extract"
  mkdir -p "$extract"
  unzip -q -o "$zip" -d "$extract"

  local top
  top="$(find "$extract" -mindepth 1 -maxdepth 1 -type d | head -1 || true)"
  if [[ -n "$top" ]] && [[ "$(find "$extract" -mindepth 1 -maxdepth 1 | wc -l)" -eq 1 ]] && is_pack_root "$top"; then
    process_dir "$top"
  else
    process_dir "$extract"
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "  dry-run: zip not rewritten"
    return
  fi
  if [[ -n "$ZIP_OUT" ]]; then
    mkdir -p "$ZIP_OUT"
    out="$ZIP_OUT/${base}.noeol.zip"
  else
    out="$(dirname "$zip")/${base}.noeol.zip"
  fi
  rm -f "$out"
  ( cd "$extract" && zip -qr "$out" . )
  echo "  wrote $out"
}

main() {
  local t
  for t in "${TARGETS[@]}"; do
    if [[ -f "$t" && "$t" == *.zip ]]; then
      process_zip "$t"
    elif [[ -d "$t" ]]; then
      process_dir "$t"
    else
      echo "SKIP missing: $t"
    fi
  done
  echo
  echo "== DONE =="
  echo "Log: $LOG"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "Dry-run only. Re-run without --dry-run (or with --apply) to write."
  fi
}

main
