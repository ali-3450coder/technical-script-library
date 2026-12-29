#!/usr/bin/env bash
# Sorts the files of a folder into subfolders by type. Previews by default.
# Ders   : lessons/1-basics/09-kosul-dongu.md
# Rehber : reference/files.md
# Kart   : scripts/files/organize-files.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: organize-files.sh [--path DIR] [--apply | --undo] [--yes]

  --path DIR  Folder to organize (default: your Downloads folder)
  --apply     Move the files after asking
  --undo      Move the logged files back after asking
  --yes       Skip the question; requires --apply or --undo
  -h, --help  Show this help text

Without --apply or --undo only a preview is printed. Only files directly in the
folder are moved and nothing is overwritten. Unknown types, hidden files and
unfinished downloads stay where they are.

Exit codes:
  0  Success, preview or cancelled
  1  Some files could not be moved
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

FOLDERS=(Archives Audio Documents Images Programs Videos)
folder_of() {
  case "$1" in
    jpg|jpeg|png|gif|webp|bmp|svg|heic|tif|tiff|ico|raw|psd) printf 'Images' ;;
    mp4|mkv|mov|avi|webm|wmv|m4v|mpg|mpeg) printf 'Videos' ;;
    mp3|wav|flac|m4a|ogg|aac|wma|opus) printf 'Audio' ;;
    pdf|doc|docx|xls|xlsx|ppt|pptx|odt|ods|odp|txt|md|rtf|csv|epub) printf 'Documents' ;;
    zip|rar|7z|tar|gz|tgz|bz2|xz|zst|iso) printf 'Archives' ;;
    exe|msi|msix|appx|apk|deb|rpm|appimage) printf 'Programs' ;;
  esac
}

TARGET=""
APPLY=0
UNDO=0
YES=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --path)
      [[ $# -ge 2 && -n "$2" ]] || fail "--path needs a folder"
      TARGET="$2"
      shift
      ;;
    --apply) APPLY=1 ;;
    --undo) UNDO=1 ;;
    --yes) YES=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done
if (( APPLY && UNDO )); then fail "use either --apply or --undo"; fi
if (( YES && ! APPLY && ! UNDO )); then fail "--yes requires --apply or --undo"; fi
if [[ -z "$TARGET" ]]; then
  TARGET="$(xdg-user-dir DOWNLOAD 2>/dev/null)" || TARGET=""
  # xdg-user-dir answers with the home folder when Downloads is not defined.
  if [[ -z "$TARGET" || "${TARGET%/}" == "${HOME:-}" ]]; then TARGET="${HOME:-}/Downloads"; fi
fi
resolve_target
[[ ! -e "$ROOT/.git" ]] || fail "refusing to organize a Git repository: $ROOT"
LOG="$ROOT/.organize-files.log"

# Moves without overwriting. Old mv versions report success even when they skip.
move_file() {
  [[ ! -e "$2" && ! -L "$2" ]] || return 1
  mv -n -T -- "$1" "$2" 2>/dev/null || return 1
  [[ ! -e "$1" && ! -L "$1" ]]
}

if (( UNDO )); then
  if [[ ! -f "$LOG" || -L "$LOG" ]]; then
    echo "Nothing to undo."
    exit 0
  fi
  mapfile -t moves < <(LC_ALL=C sort -u -- "$LOG")
  confirm "Move ${#moves[@]} files back to $ROOT?" || { echo "Cancelled."; exit 0; }
  done_count=0
  left=()
  for move in "${moves[@]}"; do
    folder="${move%%/*}"
    name="${move#*/}"
    # Accept only lines that this script could have written.
    [[ " ${FOLDERS[*]} " == *" $folder "* && -n "$name" && "$name" != */* && "$name" != . && "$name" != .. ]] || continue
    [[ ! -L "$ROOT/$folder" && -f "$ROOT/$folder/$name" ]] || continue
    if move_file "$ROOT/$folder/$name" "$ROOT/$name"; then
      done_count=$(( done_count + 1 ))
    else
      echo "Skipped: $move could not be moved back." >&2
      left+=("$move")
    fi
  done
  # rmdir removes only empty folders.
  for folder in "${FOLDERS[@]}"; do
    [[ ! -L "$ROOT/$folder" ]] || continue
    rmdir -- "${ROOT:?}/${folder:?}" 2>/dev/null || true
  done
  if (( ${#left[@]} )); then
    printf '%s\n' "${left[@]}" >"$LOG"
  else
    rm -f -- "${LOG:?}"
  fi
  echo "Moved $done_count files back."
  (( ${#left[@]} == 0 )) || exit 1
  exit 0
fi

plan=()
left_count=0
for file in "$ROOT"/*; do
  [[ -f "$file" && ! -L "$file" ]] || continue
  name="${file##*/}"
  folder=""
  if [[ "$name" == *.* && "$name" != *$'\n'* ]]; then
    extension="$(LC_ALL=C tr '[:upper:]' '[:lower:]' <<<"${name##*.}")"
    folder="$(folder_of "$extension")"
  fi
  if [[ -z "$folder" ]]; then
    left_count=$(( left_count + 1 ))
  elif [[ -e "$ROOT/$folder/$name" || -L "$ROOT/$folder" ]]; then
    echo "Skipped: $folder/$name already exists or the folder is a link." >&2
    left_count=$(( left_count + 1 ))
  else
    plan+=("$folder/$name")
  fi
done

if (( ${#plan[@]} == 0 )); then
  echo "Nothing to organize in $ROOT."
  exit 0
fi
for folder in "${FOLDERS[@]}"; do
  group=()
  for entry in "${plan[@]}"; do
    [[ "$entry" != "$folder/"* ]] || group+=("${entry#*/}")
  done
  (( ${#group[@]} )) || continue
  echo "$folder (${#group[@]})"
  printf '  %s\n' "${group[@]}"
done
printf '\n%s files to move, %s left in place, in %s.\n' "${#plan[@]}" "$left_count" "$ROOT"
if (( ! APPLY )); then
  echo "Preview only. Add --apply to move the files."
  exit 0
fi
confirm "Move ${#plan[@]} files?" || { echo "Cancelled."; exit 0; }

done_count=0
for entry in "${plan[@]}"; do
  if mkdir -p -- "$ROOT/${entry%%/*}" 2>/dev/null && move_file "$ROOT/${entry#*/}" "$ROOT/$entry"; then
    done_count=$(( done_count + 1 ))
    printf '%s\n' "$entry" >>"$LOG"
  else
    echo "Skipped: ${entry#*/} could not be moved." >&2
  fi
done
echo "Moved $done_count files. Run with --undo to put them back."
(( done_count == ${#plan[@]} )) || exit 1
