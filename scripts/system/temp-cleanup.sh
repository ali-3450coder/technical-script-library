#!/usr/bin/env bash
# Deletes old temporary files of the current user after showing the total and asking.
# Ders   : lessons/3-sysadmin/18-disk-depolama.md
# Rehber : reference/system.md
# Kart   : scripts/system/temp-cleanup.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: temp-cleanup.sh [--path DIR] [--days N] [--dry-run | --yes]

  --path DIR  Folder to clean (default: $TMPDIR or /tmp)
  --days N    Minimum age in days, 1 or more (default: 7)
  --dry-run   Show what would be deleted and stop
  --yes       Skip the question; accepted only inside the temp folder
  -h, --help  Show this help text

A file is old when it was neither changed nor read for N days. Only your own
regular files are deleted. Open files are skipped and counted, folders are kept
and links are never followed.

Exit codes:
  0  Success or cancelled
  1  Runtime error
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

format_size() {
  LC_ALL=C awk -v b="$1" 'BEGIN {
    if (b >= 1073741824) printf "%.1f GB", b / 1073741824
    else if (b >= 1048576) printf "%.1f MB", b / 1048576
    else printf "%.1f KB", b / 1024
  }'
}

resolve_target() {
  [[ -n "$TARGET" && -d "$TARGET" ]] || fail "target folder not found: $TARGET"
  [[ -r "$TARGET" && -x "$TARGET" ]] || fail "target folder is not accessible: $TARGET"
  ROOT="$(cd -- "$TARGET" && pwd -P)" || fail "target folder could not be resolved: $TARGET"
  local home_abs
  home_abs="$(cd -- "${HOME:-/}" 2>/dev/null && pwd -P)" || home_abs="/"
  # Refuse the root, the home folder, system folders and everything above them.
  case "$ROOT/" in
    //|/bin/*|/boot/*|/dev/*|/etc/*|/lib*/*|/proc/*|/run/|/sbin/*|/sys/*|/usr/*|/var/|/var/lib/*|/home/|/root/|/mnt/|/mnt/?/|/mnt/?/[Ww][Ii][Nn][Dd][Oo][Ww][Ss]/*)
      fail "refusing to work on a system or home folder: $ROOT" ;;
  esac
  if [[ "$home_abs/" == "$ROOT/"* ]]; then
    fail "refusing to work on a system or home folder: $ROOT"
  fi
}

TEMP_DIR="${TMPDIR:-/tmp}"
TARGET="$TEMP_DIR"
DAYS=7
DRY_RUN=0
YES=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --path)
      [[ $# -ge 2 ]] || fail "--path needs a folder"
      TARGET="$2"
      shift
      ;;
    --days)
      [[ $# -ge 2 ]] || fail "--days needs a number"
      DAYS="$2"
      shift
      ;;
    --dry-run) DRY_RUN=1 ;;
    --yes) YES=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done
if (( DRY_RUN && YES )); then fail "use either --dry-run or --yes"; fi
[[ "$DAYS" =~ ^[1-9][0-9]{0,4}$ ]] || fail "--days must be 1 or more: $DAYS"
resolve_target
if (( YES )); then
  temp_abs="$(cd -- "$TEMP_DIR" 2>/dev/null && pwd -P)" || temp_abs=""
  if [[ -z "$temp_abs" || "$temp_abs" == / || "$ROOT/" != "$temp_abs/"* ]]; then
    fail "--yes is accepted only inside your temp folder. Run without it and answer the question."
  fi
fi

minutes=$(( DAYS * 1440 ))
declare -A open_files=()
while IFS= read -r -d '' file; do
  open_files["$file"]=1
done < <(find /proc/[0-9]*/fd -lname "$ROOT/*" -printf '%l\0' 2>/dev/null || true)

sizes=()
files=()
bytes=0
in_use=0
while IFS= read -r -d '' record; do
  size="${record%%$'\t'*}"
  file="${record#*$'\t'}"
  if [[ -n "${open_files[$file]:-}" ]]; then
    in_use=$(( in_use + 1 ))
    continue
  fi
  sizes+=("$size")
  files+=("$file")
  bytes=$(( bytes + size ))
done < <(find "$ROOT" -xdev -type f -user "$(id -u)" -mmin "+$minutes" -amin "+$minutes" -printf '%s\t%p\0' 2>/dev/null |
  LC_ALL=C sort -z -t $'\t' -k1,1nr || true)

if (( ${#files[@]} == 0 )); then
  echo "No file older than $DAYS days in $ROOT. Skipped $in_use files in use."
  exit 0
fi
echo "${#files[@]} files older than $DAYS days, $(format_size "$bytes"), in $ROOT."
if (( DRY_RUN )); then
  for (( i = 0; i < ${#files[@]} && i < 10; i++ )); do
    printf '  %10s  %s\n' "$(format_size "${sizes[i]}")" "${files[i]#"$ROOT"/}"
  done
  echo "Dry-Run: No file deleted."
  exit 0
fi
confirm "Delete ${#files[@]} files permanently?" || { echo "Cancelled."; exit 0; }

deleted=0
freed=0
for (( i = 0; i < ${#files[@]}; i++ )); do
  if rm -f -- "${files[i]:?}" 2>/dev/null; then
    deleted=$(( deleted + 1 ))
    freed=$(( freed + sizes[i] ))
  fi
done
echo "Deleted $deleted files, freed $(format_size "$freed"). Skipped $(( in_use + ${#files[@]} - deleted )) files in use or protected."
