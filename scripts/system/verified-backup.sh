#!/usr/bin/env bash
# Creates a dated tar.gz backup of a directory and verifies it by restoring and comparing hashes.
# Ders   : lessons/3-sysadmin/21-yedekleme.md
# Rehber : reference/files.md
# Kart   : scripts/system/verified-backup.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: verified-backup.sh --source DIR --dest DIR [--name FILE] [--dry-run | --json]
       verified-backup.sh --source DIR --verify-only FILE [--dry-run | --json]

  --source DIR         Source directory to back up or compare against (required)
  --dest DIR           Destination directory for the archive (required unless --verify-only)
  --name FILE          Optional custom archive filename inside --dest (no '/' or '..')
                       Defaults to '<basename>-<YYYY-MM-DD>.tar.gz'
  --verify-only FILE   Extract and verify an existing .tar.gz archive against --source
                       (cannot be combined with --dest or --name)
  --dry-run            Show planned source, archive path, and file count without changing files
  --json               Print structured output as JSON (cannot be used with --dry-run)
  -h, --help           Show this help text

Exit codes:
  0    Backup created and verified (or --verify-only matched every file, or --dry-run succeeded)
  1    Archive creation or verification failed (corrupted archive or file mismatch)
  2    Usage or safety validation error (missing path, dest inside source, existing archive, invalid flags)
  127  Required command (tar, diff, mktemp, or sha256sum/shasum) not found
USAGE
}

fail() {
  echo "Error: $1" >&2
  exit 2
}

json_escape() {
  local s="$1"
  if [[ "$s" != *'"'* && "$s" != *'\'* && "$s" != *[[:cntrl:]]* ]]; then
    printf '%s' "$s"
    return 0
  fi
  local out="" i ch code
  for (( i = 0; i < ${#s}; i++ )); do
    ch="${s:i:1}"
    case "$ch" in
      '\')   out+='\\' ;;
      '"')   out+='\"' ;;
      $'\b') out+='\b' ;;
      $'\f') out+='\f' ;;
      $'\n') out+='\n' ;;
      $'\r') out+='\r' ;;
      $'\t') out+='\t' ;;
      [[:cntrl:]])
        LC_ALL=C printf -v code '%d' "'$ch"
        printf -v ch '\\u%04x' "$code"
        out+="$ch"
        ;;
      *)     out+="$ch" ;;
    esac
  done
  printf '%s' "$out"
}

SOURCE_DIR=""
DEST_DIR=""
DEST_SET=0
ARCHIVE_NAME=""
NAME_SET=0
VERIFY_ONLY=""
VERIFY_ONLY_SET=0
DRY_RUN=0
JSON_OUT=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --source)
      [[ $# -ge 2 ]] || fail "--source requires a directory"
      SOURCE_DIR="$2"
      shift
      ;;
    --dest)
      [[ $# -ge 2 ]] || fail "--dest requires a directory"
      DEST_DIR="$2"
      DEST_SET=1
      shift
      ;;
    --name)
      [[ $# -ge 2 ]] || fail "--name requires a filename"
      ARCHIVE_NAME="$2"
      NAME_SET=1
      shift
      ;;
    --verify-only)
      [[ $# -ge 2 ]] || fail "--verify-only requires an archive file path"
      VERIFY_ONLY="$2"
      VERIFY_ONLY_SET=1
      shift
      ;;
    --dry-run) DRY_RUN=1 ;;
    --json) JSON_OUT=1 ;;
    -h|--help) usage; exit 0 ;;
    --)
      shift
      if [[ $# -gt 0 ]]; then
        fail "unexpected positional argument: $1"
      fi
      break
      ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done

if (( JSON_OUT && DRY_RUN )); then
  fail "use either --json or --dry-run"
fi

if (( VERIFY_ONLY_SET )); then
  if [[ -z "$VERIFY_ONLY" ]]; then
    fail "--verify-only requires an archive file path"
  fi
  if (( DEST_SET || NAME_SET )); then
    fail "--verify-only cannot be combined with --dest or --name"
  fi
fi

if [[ -z "$SOURCE_DIR" ]]; then
  fail "--source is required"
fi

for cmd in tar diff cmp mktemp; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: required command not found: $cmd" >&2
    exit 127
  fi
done

HASH_TOOL=""
if command -v sha256sum >/dev/null 2>&1; then
  HASH_TOOL="sha256sum"
elif command -v shasum >/dev/null 2>&1; then
  HASH_TOOL="shasum"
else
  echo "Error: neither sha256sum nor shasum found." >&2
  exit 127
fi

hash_file() {
  local file="$1" out hash
  if [[ "$HASH_TOOL" == "sha256sum" ]]; then
    out="$(sha256sum -- "$file")" || return 1
  else
    out="$(shasum -a 256 -- "$file")" || return 1
  fi
  out="${out#\\}"
  hash="${out%%[[:space:]]*}"
  printf '%s' "${hash,,}"
}

file_size_bytes() {
  local path="$1" size=""
  if size="$(stat -c '%s' -- "$path" 2>/dev/null)" && [[ "$size" =~ ^[0-9]+$ ]]; then
    printf '%s' "$size"
    return 0
  fi
  if size="$(stat -f '%z' -- "$path" 2>/dev/null)" && [[ "$size" =~ ^[0-9]+$ ]]; then
    printf '%s' "$size"
    return 0
  fi
  size="$(wc -c < "$path")" || return 1
  size="${size//[[:space:]]/}"
  printf '%s' "$size"
}

if [[ ! -d "$SOURCE_DIR" ]]; then
  fail "source directory not found: $SOURCE_DIR"
fi
if [[ ! -r "$SOURCE_DIR" || ! -x "$SOURCE_DIR" ]]; then
  fail "source directory is not accessible: $SOURCE_DIR"
fi

if ! source_abs="$(cd -- "$SOURCE_DIR" && pwd -P)"; then
  fail "failed to resolve source directory: $SOURCE_DIR"
fi
if [[ "$source_abs" != "/" ]]; then
  source_abs="${source_abs%/}"
fi
source_prefix="${source_abs%/}/"

dest_abs=""
archive_path=""

if (( VERIFY_ONLY_SET )); then
  if [[ ! -f "$VERIFY_ONLY" || ! -r "$VERIFY_ONLY" ]]; then
    fail "archive file not found or unreadable: $VERIFY_ONLY"
  fi
  if [[ "$VERIFY_ONLY" == */* ]]; then
    arch_dir="${VERIFY_ONLY%/*}"
    [[ -n "$arch_dir" ]] || arch_dir="/"
    arch_base="${VERIFY_ONLY##*/}"
  else
    arch_dir="."
    arch_base="$VERIFY_ONLY"
  fi
  if ! arch_dir_abs="$(cd -- "$arch_dir" && pwd -P)"; then
    fail "failed to resolve archive directory: $arch_dir"
  fi
  if [[ "$arch_dir_abs" == "/" ]]; then
    archive_path="/${arch_base}"
  else
    archive_path="${arch_dir_abs%/}/${arch_base}"
  fi
else
  if [[ -z "$DEST_DIR" ]]; then
    fail "--dest is required"
  fi
  if [[ ! -d "$DEST_DIR" ]]; then
    fail "destination directory not found: $DEST_DIR"
  fi
  if [[ ! -w "$DEST_DIR" || ! -x "$DEST_DIR" ]]; then
    fail "destination directory is not writable: $DEST_DIR"
  fi

  if ! dest_abs="$(cd -- "$DEST_DIR" && pwd -P)"; then
    fail "failed to resolve destination directory: $DEST_DIR"
  fi
  if [[ "$dest_abs" != "/" ]]; then
    dest_abs="${dest_abs%/}"
  fi

  if [[ "$dest_abs" == "$source_abs" || "$dest_abs" == "${source_prefix}"* ]]; then
    fail "destination directory cannot be equal to or inside source directory: $dest_abs"
  fi

  if (( NAME_SET )); then
    if [[ -z "$ARCHIVE_NAME" || "$ARCHIVE_NAME" == "." || "$ARCHIVE_NAME" == ".." || \
          "$ARCHIVE_NAME" == */* || "$ARCHIVE_NAME" == *\\* || \
          "$ARCHIVE_NAME" == *..* || "$ARCHIVE_NAME" == *[[:cntrl:]]* ]]; then
      fail "invalid archive --name value: $ARCHIVE_NAME"
    fi
  else
    source_leaf="${source_abs##*/}"
    [[ -n "$source_leaf" ]] || source_leaf="backup"
    ARCHIVE_NAME="${source_leaf}-$(date +%F).tar.gz"
  fi

  if [[ "$dest_abs" == "/" ]]; then
    archive_path="/${ARCHIVE_NAME}"
  else
    archive_path="${dest_abs}/${ARCHIVE_NAME}"
  fi

  if [[ -e "$archive_path" || -L "$archive_path" ]]; then
    fail "archive already exists (refusing to overwrite): $archive_path"
  fi
fi

count_files() {
  local dir="$1" n=0
  while IFS= read -r -d '' _; do
    n=$(( n + 1 ))
  done < <(find "$dir" -type f -print0)
  printf '%d' "$n"
}

write_manifest() {
  local root_dir="$1" out_file="$2"
  local root_pref="${root_dir%/}/"
  local file rel digest
  : > "$out_file"
  while IFS= read -r -d '' file; do
    rel="${file#"$root_pref"}"
    digest="$(hash_file "$file")" || return 1
    printf '%s  %s\n' "$digest" "$rel" >> "$out_file"
  done < <(find "$root_dir" -type f -print0 | LC_ALL=C sort -z)
}

file_count="$(count_files "$source_abs")"

if (( DRY_RUN )); then
  if (( VERIFY_ONLY_SET )); then
    echo "Dry-Run: would verify archive '$archive_path' against '$source_abs' (${file_count} file(s))."
  else
    echo "Dry-Run: would back up ${file_count} file(s) from '$source_abs' to '$archive_path' and verify."
  fi
  exit 0
fi

tmp_dir=""
staging_archive=""
cleanup() {
  if [[ -n "${tmp_dir:-}" && -d "$tmp_dir" ]]; then
    chmod -R u+rwX -- "$tmp_dir" 2>/dev/null || true
    rm -rf -- "$tmp_dir" || true
  fi
  if [[ -n "${staging_archive:-}" && -e "$staging_archive" ]]; then
    rm -f -- "$staging_archive"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

base_tmp="${TMPDIR:-/tmp}"
base_tmp="${base_tmp%/}"
[[ -n "$base_tmp" ]] || base_tmp="/"
tmp_dir="$(mktemp -d "${base_tmp}/verified-backup.XXXXXX")"

emit_failure() {
  local reason="$1" size_bytes="${2:-0}"
  echo "Error: $reason" >&2
  if (( JSON_OUT )); then
    printf '{"source":"%s","archive":"%s","file_count":%d,"size_bytes":%d,"verified":false,"status":"failed"}\n' \
      "$(json_escape "$source_abs")" \
      "$(json_escape "$archive_path")" \
      "$file_count" \
      "$size_bytes"
  fi
  exit 1
}

target_archive="$archive_path"
size_bytes=0

if (( ! VERIFY_ONLY_SET )); then
  staging_archive="$(mktemp "${dest_abs%/}/.${ARCHIVE_NAME}.tmp.XXXXXX")"
  if ! tar -czf "$staging_archive" -C "$source_abs" . 2>"${tmp_dir}/tar_create.err"; then
    err_detail="$(tr '\r\n' ' ' < "${tmp_dir}/tar_create.err" 2>/dev/null || true)"
    emit_failure "archive creation failed: ${err_detail:-tar returned non-zero}" 0
  fi
  target_archive="$staging_archive"
fi

size_bytes="$(file_size_bytes "$target_archive" 2>/dev/null || printf '0')"

restore_dir="${tmp_dir}/restore"
mkdir -p -- "$restore_dir"

if ! tar -xzf "$target_archive" -C "$restore_dir" 2>"${tmp_dir}/tar_extract.err"; then
  err_detail="$(tr '\r\n' ' ' < "${tmp_dir}/tar_extract.err" 2>/dev/null || true)"
  emit_failure "archive verification failed (extract error): ${err_detail:-tar returned non-zero}" "$size_bytes"
fi

if ! diff -rq --no-dereference -- "$source_abs" "$restore_dir" >"${tmp_dir}/diff.out" 2>&1; then
  diff_detail="$(tr '\r\n' ' ' < "${tmp_dir}/diff.out" 2>/dev/null || true)"
  emit_failure "archive verification failed (directory mismatch): ${diff_detail:-diff detected differences}" "$size_bytes"
fi

if ! write_manifest "$source_abs" "${tmp_dir}/source.sha256"; then
  emit_failure "archive verification failed (could not hash source files)" "$size_bytes"
fi
if ! write_manifest "$restore_dir" "${tmp_dir}/restore.sha256"; then
  emit_failure "archive verification failed (could not hash restored files)" "$size_bytes"
fi
if ! cmp -s -- "${tmp_dir}/source.sha256" "${tmp_dir}/restore.sha256"; then
  emit_failure "archive verification failed (SHA-256 manifest mismatch)" "$size_bytes"
fi

if (( ! VERIFY_ONLY_SET )); then
  if [[ -e "$archive_path" || -L "$archive_path" ]]; then
    emit_failure "destination archive appeared concurrently: $archive_path" "$size_bytes"
  fi
  if ! mv -n -- "$staging_archive" "$archive_path"; then
    emit_failure "failed to finalize archive without overwriting: $archive_path" "$size_bytes"
  fi
  if [[ ! -f "$archive_path" || -e "$staging_archive" ]]; then
    emit_failure "failed to finalize archive without overwriting: $archive_path" "$size_bytes"
  fi
  staging_archive=""
  size_bytes="$(file_size_bytes "$archive_path" 2>/dev/null || printf '%s' "$size_bytes")"
fi

if (( JSON_OUT )); then
  printf '{"source":"%s","archive":"%s","file_count":%d,"size_bytes":%d,"verified":true,"status":"verified"}\n' \
    "$(json_escape "$source_abs")" \
    "$(json_escape "$archive_path")" \
    "$file_count" \
    "$size_bytes"
  exit 0
fi

printf 'Source    : %s\n' "$source_abs"
printf 'Archive   : %s\n' "$archive_path"
printf 'Files     : %d\n' "$file_count"
printf 'SizeBytes : %d\n' "$size_bytes"
printf 'Verified  : true\n'
printf 'Status    : verified\n'
exit 0
