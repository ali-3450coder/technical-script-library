#!/usr/bin/env bash
# Finds files with identical content and shows the space they waste. Read-only.
# Ders   : lessons/2-security/16-dosya-dogrulama.md
# Rehber : reference/files.md
# Kart   : scripts/files/duplicate-files.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: duplicate-files.sh [--path DIR] [--min-size-kb N] [--json]

  --path DIR       Folder to scan with its subfolders (default: .)
  --min-size-kb N  Ignore files smaller than this (default: 1)
  --json           Print one JSON object with wasted_bytes, skipped and groups
  -h, --help       Show this help text

Compares sizes first, then SHA-256. Empty files, links and extra names of the
same file (hard links) are ignored. Nothing is deleted.

Exit codes:
  0  Success (also when nothing is found)
  1  Runtime error
  2  Invalid usage
USAGE
}

fail() {
  echo "Error: $1" >&2
  exit "${2:-2}"
}

json_escape() {
  local s="$1" out="" i ch code
  if [[ "$s" != *'"'* && "$s" != *'\'* && "$s" != *[[:cntrl:]]* ]]; then
    printf '%s' "$s"
    return 0
  fi
  for (( i = 0; i < ${#s}; i++ )); do
    ch="${s:i:1}"
    case "$ch" in
      '\') out+='\\' ;;
      '"') out+='\"' ;;
      [[:cntrl:]])
        LC_ALL=C printf -v code '%d' "'$ch"
        printf -v ch '\\u%04x' "$code"
        out+="$ch"
        ;;
      *) out+="$ch" ;;
    esac
  done
  printf '%s' "$out"
}

format_size() {
  LC_ALL=C awk -v b="$1" 'BEGIN {
    if (b >= 1073741824) printf "%.1f GB", b / 1073741824
    else if (b >= 1048576) printf "%.1f MB", b / 1048576
    else printf "%.1f KB", b / 1024
  }'
}

TARGET="."
MIN_KB=1
JSON_OUT=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --path)
      [[ $# -ge 2 ]] || fail "--path needs a folder"
      TARGET="$2"
      shift
      ;;
    --min-size-kb)
      [[ $# -ge 2 ]] || fail "--min-size-kb needs a number"
      MIN_KB="$2"
      shift
      ;;
    --json) JSON_OUT=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done
[[ "$MIN_KB" =~ ^(0|[1-9][0-9]{0,9})$ ]] || fail "--min-size-kb must be 0 or more: $MIN_KB"
[[ -n "$TARGET" && -d "$TARGET" ]] || fail "target folder not found: $TARGET"
ROOT="$(cd -- "$TARGET" 2>/dev/null && pwd -P)" || fail "target folder is not accessible: $TARGET"
cd -- "$ROOT"

work="$(mktemp -d)"
trap 'rm -rf -- "${work:?}"' EXIT

min_bytes=$(( MIN_KB * 1024 ))
(( min_bytes > 0 )) || min_bytes=1
find . -type f -size "+$(( min_bytes - 1 ))c" -printf '%s\t%D:%i\t%P\0' 2>"$work/errors" |
  LC_ALL=C sort -z -t $'\t' -k1,1n -k2,2 >"$work/files" || true
skipped="$(wc -l <"$work/errors")"

# Keep only files that share their size with a different file.
candidates=0
prev_size=""
prev_inode=""
prev_name=""
prev_kept=1
while IFS= read -r -d '' record; do
  size="${record%%$'\t'*}"
  rest="${record#*$'\t'}"
  inode="${rest%%$'\t'*}"
  name="${rest#*$'\t'}"
  if [[ "$size" == "$prev_size" ]]; then
    [[ "$inode" != "$prev_inode" ]] || continue
    if (( ! prev_kept )); then
      printf './%s\0' "$prev_name"
      candidates=$(( candidates + 1 ))
    fi
    printf './%s\0' "$name"
    candidates=$(( candidates + 1 ))
    prev_kept=1
  else
    prev_kept=0
  fi
  prev_size="$size"
  prev_inode="$inode"
  prev_name="$name"
done <"$work/files" >"$work/candidates"

xargs -0 -r sha256sum -z -- <"$work/candidates" 2>/dev/null | LC_ALL=C sort -z >"$work/hashes" || true

# One line per group: wasted bytes, size, count, hash. Names go to their own file.
hashed=0
prev_hash=""
names=()
flush_group() {
  local size wasted
  (( ${#names[@]} > 1 )) || return 0
  size="$(stat -c '%s' -- "./${names[0]}" 2>/dev/null)" || return 0
  wasted=$(( size * (${#names[@]} - 1) ))
  printf '%s\t%s\t%s\t%s\n' "$wasted" "$size" "${#names[@]}" "$prev_hash" >>"$work/groups"
  printf '%s\0' "${names[@]}" >"$work/names-$prev_hash"
}
while IFS= read -r -d '' record; do
  hashed=$(( hashed + 1 ))
  hash="${record%% *}"
  if [[ "$hash" != "$prev_hash" ]]; then
    flush_group
    names=()
    prev_hash="$hash"
  fi
  # "HASH  ./name": drop the hash, two separator characters and "./".
  names+=("${record:$(( ${#hash} + 4 ))}")
done <"$work/hashes"
flush_group
skipped=$(( skipped + candidates - hashed ))

groups=()
total=0
if [[ -s "$work/groups" ]]; then
  mapfile -t groups < <(LC_ALL=C sort -t $'\t' -k1,1nr -k4,4 "$work/groups")
fi
for group in ${groups[@]+"${groups[@]}"}; do
  total=$(( total + ${group%%$'\t'*} ))
done

if (( JSON_OUT )); then
  printf '{"wasted_bytes":%s,"skipped":%s,"groups":[' "$total" "$skipped"
  sep=""
  for group in ${groups[@]+"${groups[@]}"}; do
    IFS=$'\t' read -r wasted size count hash <<<"$group"
    printf '%s{"size_bytes":%s,"count":%s,"wasted_bytes":%s,"sha256":"%s","files":[' "$sep" "$size" "$count" "$wasted" "$hash"
    sep=""
    while IFS= read -r -d '' name; do
      printf '%s"%s"' "$sep" "$(json_escape "$name")"
      sep=","
    done <"$work/names-$hash"
    printf ']}'
    sep=","
  done
  printf ']}\n'
  exit 0
fi

if (( skipped > 0 )); then echo "Skipped: $skipped unreadable items." >&2; fi
if (( ${#groups[@]} == 0 )); then
  echo "No duplicate file found."
  exit 0
fi
for group in "${groups[@]}"; do
  IFS=$'\t' read -r wasted size count hash <<<"$group"
  echo "$count copies, $(format_size "$size") each, $(format_size "$wasted") wasted"
  while IFS= read -r -d '' name; do
    printf '  %s\n' "$name"
  done <"$work/names-$hash"
  echo
done
echo "${#groups[@]} duplicate groups, $(format_size "$total") can be freed."
