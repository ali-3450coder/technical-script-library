#!/usr/bin/env bash
# Creates and verifies SHA-256 integrity manifests for a directory tree.
# Ders   : lessons/2-security/16-dosya-dogrulama.md
# Rehber : reference/files.md
# Kart   : scripts/security/folder-integrity.md
set -euo pipefail
# Compare paths byte by byte so names that are not valid UTF-8 still round-trip.
export LC_ALL=C

usage() {
  cat <<'USAGE'
Usage: folder-integrity.sh --path DIR --manifest FILE --create [--force] [--dry-run | --json]
       folder-integrity.sh --path DIR --manifest FILE --verify [--dry-run | --json]

  --path DIR       Target directory to hash or verify (required)
  --manifest FILE  Manifest file path, must be outside DIR (required)
  --create         Create a SHA-256 manifest for DIR
  --verify         Verify DIR against an existing manifest
  --force          With --create: allow overwriting an existing manifest
  --dry-run        Show what would be hashed or verified without writing files
  --json           Print structured output as JSON (cannot be used with --dry-run)
  -h, --help       Show this help text

Exit codes:
  0    Success (--create completed, or --verify found zero differences)
  1    --verify found modified, added, or removed files
  2    Invalid arguments, validation, manifest format, or I/O error
  127  Required command (sha256sum or shasum) not found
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

print_json_string_array() {
  local sep="" item esc
  printf '['
  for item in "$@"; do
    esc="$(json_escape "$item")"
    printf '%s"%s"' "$sep" "$esc"
    sep=","
  done
  printf ']'
}

TARGET_PATH=""
MANIFEST_PATH=""
CREATE=0
VERIFY=0
FORCE=0
DRY_RUN=0
JSON_OUT=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --path)
      [[ $# -ge 2 ]] || fail "--path requires a directory"
      TARGET_PATH="$2"
      shift
      ;;
    --manifest)
      [[ $# -ge 2 ]] || fail "--manifest requires a file path"
      MANIFEST_PATH="$2"
      shift
      ;;
    --create) CREATE=1 ;;
    --verify) VERIFY=1 ;;
    --force) FORCE=1 ;;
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

if (( CREATE && VERIFY )); then
  fail "use either --create or --verify"
fi
if (( ! CREATE && ! VERIFY )); then
  fail "specify either --create or --verify"
fi
if (( JSON_OUT && DRY_RUN )); then
  fail "use either --json or --dry-run"
fi
if (( FORCE && ! CREATE )); then
  fail "--force is only valid with --create"
fi
if [[ -z "$TARGET_PATH" ]]; then
  fail "--path is required"
fi
if [[ -z "$MANIFEST_PATH" ]]; then
  fail "--manifest is required"
fi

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

if [[ ! -d "$TARGET_PATH" ]]; then
  fail "target directory not found: $TARGET_PATH"
fi
if [[ ! -r "$TARGET_PATH" || ! -x "$TARGET_PATH" ]]; then
  fail "target directory is not accessible: $TARGET_PATH"
fi

if ! root_abs="$(cd -- "$TARGET_PATH" && pwd -P)"; then
  fail "failed to resolve target directory: $TARGET_PATH"
fi
if [[ "$root_abs" != "/" ]]; then
  root_abs="${root_abs%/}"
fi
root_prefix="${root_abs%/}/"

if [[ -d "$MANIFEST_PATH" ]]; then
  fail "manifest path is a directory: $MANIFEST_PATH"
fi

if [[ "$MANIFEST_PATH" == */* ]]; then
  manifest_dir="${MANIFEST_PATH%/*}"
  [[ -n "$manifest_dir" ]] || manifest_dir="/"
  manifest_base="${MANIFEST_PATH##*/}"
else
  manifest_dir="."
  manifest_base="$MANIFEST_PATH"
fi

if [[ -z "$manifest_base" || "$manifest_base" == "." || "$manifest_base" == ".." ]]; then
  fail "invalid manifest path: $MANIFEST_PATH"
fi
if [[ ! -d "$manifest_dir" ]]; then
  fail "manifest parent directory not found: $manifest_dir"
fi
if ! manifest_dir_abs="$(cd -- "$manifest_dir" && pwd -P)"; then
  fail "failed to resolve manifest parent directory: $manifest_dir"
fi

if [[ "$manifest_dir_abs" == "/" ]]; then
  manifest_abs="/${manifest_base}"
else
  manifest_abs="${manifest_dir_abs%/}/${manifest_base}"
fi

if [[ "$manifest_abs" == "$root_abs" || "$manifest_abs" == "${root_prefix}"* ]]; then
  fail "manifest file must be stored outside the target directory: $manifest_abs"
fi

collect_files() {
  local file rel
  current_files=()
  while IFS= read -r -d '' file; do
    rel="${file#"$root_prefix"}"
    if [[ "$rel" == "$file" ]]; then
      fail "unexpected file outside target directory: $file"
    fi
    if [[ "$rel" == *$'\n'* || "$rel" == *$'\r'* ]]; then
      fail "unsupported newline character in file path: $rel"
    fi
    current_files+=("$rel")
  done < <(find "$root_abs" -type f -print0 | sort -z)
  # An unreadable subfolder must not produce an incomplete but successful result.
  wait "$!" || fail "failed to scan target directory: $root_abs"
}

current_files=()

if (( CREATE )); then
  if [[ -e "$manifest_abs" ]] && (( ! FORCE )); then
    fail "manifest already exists: $manifest_abs (use --force to overwrite)"
  fi

  collect_files

  if (( DRY_RUN )); then
    echo "Dry-Run: would hash ${#current_files[@]} file(s) from '$root_abs' and write manifest to '$manifest_abs'."
    exit 0
  fi

  manifest_lines=()
  if (( ${#current_files[@]} > 0 )); then
    for rel in "${current_files[@]}"; do
      if ! digest="$(hash_file "${root_prefix}${rel}")"; then
        fail "failed to hash file: ${root_prefix}${rel}"
      fi
      manifest_lines+=("${digest}  ${rel}")
    done
  fi

  if ! (
    if (( ${#manifest_lines[@]} > 0 )); then
      printf '%s\n' "${manifest_lines[@]}" > "$manifest_abs"
    else
      : > "$manifest_abs"
    fi
  ); then
    fail "failed to write manifest: $manifest_abs"
  fi

  if (( JSON_OUT )); then
    printf '{"mode":"create","path":"%s","manifest":"%s","file_count":%d}\n' \
      "$(json_escape "$root_abs")" \
      "$(json_escape "$manifest_abs")" \
      "${#current_files[@]}"
    exit 0
  fi

  echo "Created manifest '$manifest_abs' (${#current_files[@]} file(s) hashed from '$root_abs')."
  exit 0
fi

# Verify mode
if [[ ! -f "$manifest_abs" || ! -r "$manifest_abs" ]]; then
  fail "manifest file not found or unreadable: $manifest_abs"
fi

declare -A manifest_hashes=()
manifest_paths=()
line_no=0
hash_re='^([0-9a-fA-F]{64})  (.+)$'
while IFS= read -r line || [[ -n "$line" ]]; do
  line_no=$(( line_no + 1 ))
  line="${line%$'\r'}"
  if (( line_no == 1 )); then
    line="${line#$'\xef\xbb\xbf'}"
  fi
  if [[ ! "$line" =~ $hash_re ]]; then
    fail "malformed manifest at line ${line_no}: $manifest_abs"
  fi
  m_hash="${BASH_REMATCH[1],,}"
  m_path="${BASH_REMATCH[2]}"
  if [[ "$m_path" == /* || "$m_path" == ".." || "$m_path" == ../* || "$m_path" == */.. || "$m_path" == */../* ]]; then
    fail "invalid relative path in manifest at line ${line_no}: $m_path"
  fi
  if [[ -n "${manifest_hashes[$m_path]+x}" ]]; then
    fail "duplicate entry in manifest at line ${line_no}: $m_path"
  fi
  manifest_hashes["$m_path"]="$m_hash"
  manifest_paths+=("$m_path")
done < "$manifest_abs"

collect_files

if (( DRY_RUN )); then
  echo "Dry-Run: would verify ${#current_files[@]} file(s) in '$root_abs' against '$manifest_abs' (${#manifest_paths[@]} manifest entries)."
  exit 0
fi

declare -A current_seen=()
modified=()
added=()
removed=()

if (( ${#current_files[@]} > 0 )); then
  for rel in "${current_files[@]}"; do
    current_seen["$rel"]=1
    if [[ -z "${manifest_hashes[$rel]+x}" ]]; then
      added+=("$rel")
    else
      if ! actual_hash="$(hash_file "${root_prefix}${rel}")"; then
        fail "failed to hash file: ${root_prefix}${rel}"
      fi
      if [[ "$actual_hash" != "${manifest_hashes[$rel]}" ]]; then
        modified+=("$rel")
      fi
    fi
  done
fi

if (( ${#manifest_paths[@]} > 0 )); then
  for m_path in "${manifest_paths[@]}"; do
    if [[ -z "${current_seen[$m_path]+x}" ]]; then
      removed+=("$m_path")
    fi
  done
fi

if (( ${#removed[@]} > 1 )); then
  sorted_removed=()
  while IFS= read -r -d '' item; do
    sorted_removed+=("$item")
  done < <(printf '%s\0' "${removed[@]}" | LC_ALL=C sort -z)
  removed=("${sorted_removed[@]}")
fi

total_diffs=$(( ${#modified[@]} + ${#added[@]} + ${#removed[@]} ))
if (( total_diffs == 0 )); then
  status_str="ok"
  exit_code=0
else
  status_str="changed"
  exit_code=1
fi

if (( JSON_OUT )); then
  printf '{"mode":"verify","path":"%s","manifest":"%s","status":"%s","modified":' \
    "$(json_escape "$root_abs")" \
    "$(json_escape "$manifest_abs")" \
    "$status_str"
  if (( ${#modified[@]} > 0 )); then
    print_json_string_array "${modified[@]}"
  else
    printf '[]'
  fi
  printf ',"added":'
  if (( ${#added[@]} > 0 )); then
    print_json_string_array "${added[@]}"
  else
    printf '[]'
  fi
  printf ',"removed":'
  if (( ${#removed[@]} > 0 )); then
    print_json_string_array "${removed[@]}"
  else
    printf '[]'
  fi
  printf '}\n'
  exit "$exit_code"
fi

if (( total_diffs == 0 )); then
  echo "OK: All ${#manifest_paths[@]} files match the manifest."
  exit 0
fi

printf '%-10s %s\n' STATUS FILE
if (( ${#modified[@]} > 0 )); then
  for item in "${modified[@]}"; do
    printf '%-10s %s\n' "modified" "$item"
  done
fi
if (( ${#added[@]} > 0 )); then
  for item in "${added[@]}"; do
    printf '%-10s %s\n' "added" "$item"
  done
fi
if (( ${#removed[@]} > 0 )); then
  for item in "${removed[@]}"; do
    printf '%-10s %s\n' "removed" "$item"
  done
fi
exit 1
