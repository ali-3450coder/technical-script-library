#!/usr/bin/env bash
# Replaces text in the names of all files in a folder. Previews by default.
# Ders   : lessons/4-workflow/27-metin-isleme.md
# Rehber : reference/files.md
# Kart   : scripts/files/bulk-rename.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: bulk-rename.sh --find TEXT --replace TEXT [--path DIR] [--apply [--yes]]

  --path DIR      Folder that contains the files (default: .)
  --find TEXT     Text to find
  --replace TEXT  New text; may be empty to remove the found text
  --apply         Rename the files after asking
  --yes           Skip the question; requires --apply
  -h, --help      Show this help text

The search is literal and case-sensitive, covers the whole file name, skips
hidden files and does not enter subfolders. If two files would get the same
name, or a target exists, nothing is renamed.

Exit codes:
  0  Success, preview or no match
  1  Name conflict or rename error
  2  Invalid usage
USAGE
}

fail() {
  echo "Error: $1" >&2
  exit "${2:-2}"
}

confirm() {
  local answer=""
  (( YES )) && return 0
  read -r -p "$1 [y/N] " answer || answer=""
  [[ "$answer" == [yYeE] ]]
}

TARGET="."
FIND=""
REPLACE=""
REPLACE_SET=0
APPLY=0
YES=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --path)
      [[ $# -ge 2 ]] || fail "--path needs a folder"
      TARGET="$2"
      shift
      ;;
    --find)
      [[ $# -ge 2 ]] || fail "--find needs a text"
      FIND="$2"
      shift
      ;;
    --replace)
      [[ $# -ge 2 ]] || fail "--replace needs a text"
      REPLACE="$2"
      REPLACE_SET=1
      shift
      ;;
    --apply) APPLY=1 ;;
    --yes) YES=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done
[[ -n "$FIND" ]] || fail "--find must not be empty"
(( REPLACE_SET )) || fail "--replace is required"
[[ "$REPLACE" != */* ]] || fail "--replace contains a character that is not allowed in file names"
if (( YES && ! APPLY )); then fail "--yes requires --apply"; fi
[[ -n "$TARGET" && -d "$TARGET" ]] || fail "target folder not found: $TARGET"
ROOT="$(cd -- "$TARGET" 2>/dev/null && pwd -P)" || fail "target folder is not accessible: $TARGET"

old_names=()
new_names=()
for file in "$ROOT"/*; do
  [[ -f "$file" ]] || continue
  old="${file##*/}"
  new="${old//"$FIND"/"$REPLACE"}"
  [[ "$new" != "$old" ]] || continue
  old_names+=("$old")
  new_names+=("$new")
done
if (( ${#old_names[@]} == 0 )); then
  echo "No file name contains the text."
  exit 0
fi

declare -A seen=()
conflicts=0
for (( i = 0; i < ${#old_names[@]}; i++ )); do
  old="${old_names[i]}"
  new="${new_names[i]}"
  if [[ -z "$new" || "$new" == . || "$new" == .. ]]; then
    echo "Conflict: $old: the new name '$new' is not valid" >&2
    conflicts=1
    continue
  fi
  if [[ -n "${seen[$new]:-}" ]]; then
    echo "Conflict: $old and ${seen[$new]} would both become $new" >&2
    conflicts=1
  elif [[ -e "$ROOT/$new" || -L "$ROOT/$new" ]]; then
    echo "Conflict: $old: $new already exists" >&2
    conflicts=1
  fi
  seen["$new"]="$old"
done
(( conflicts == 0 )) || fail "nothing was renamed." 1

for (( i = 0; i < ${#old_names[@]}; i++ )); do
  printf '%s  ->  %s\n' "${old_names[i]}" "${new_names[i]}"
done
echo
if (( ! APPLY )); then
  echo "${#old_names[@]} files would be renamed. Preview only, add --apply to rename."
  exit 0
fi
confirm "Rename ${#old_names[@]} files?" || { echo "Cancelled."; exit 0; }

done_count=0
for (( i = 0; i < ${#old_names[@]}; i++ )); do
  from="$ROOT/${old_names[i]}"
  # Old mv versions report success even when -n skips, so check the source.
  if mv -n -T -- "$from" "$ROOT/${new_names[i]}" 2>/dev/null && [[ ! -e "$from" ]]; then
    done_count=$(( done_count + 1 ))
  else
    echo "Error: ${old_names[i]} could not be renamed." >&2
  fi
done
echo "Renamed $done_count files."
(( done_count == ${#old_names[@]} )) || exit 1
