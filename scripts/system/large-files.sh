#!/usr/bin/env bash
# Reports the largest files recursively under a target directory.
# Ders   : lessons/3-sysadmin/18-disk-depolama.md
# Rehber : reference/system.md
# Kart   : scripts/system/large-files.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: large-files.sh [--path DIR] [--top N] [--json | --dry-run]

  --path DIR  Target directory to scan recursively (default: .)
  --top N     Maximum number of files to report, >= 1 (default: 10)
  --json      Print the file list as a compact JSON array
  --dry-run   Print a dry-run notice without scanning files
  -h, --help  Show this help text

Exit codes:
  0  Success (read-only report completed, even if no files are found)
  1  Unexpected runtime error
  2  Invalid arguments, missing directory, or conflicting flags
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

TARGET_PATH="."
TOP="10"
JSON_OUT=0
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --path)
      [[ $# -ge 2 ]] || fail "--path requires a directory"
      TARGET_PATH="$2"
      shift
      ;;
    --top)
      [[ $# -ge 2 ]] || fail "--top requires a positive integer"
      TOP="$2"
      shift
      ;;
    --json) JSON_OUT=1 ;;
    --dry-run) DRY_RUN=1 ;;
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

top_re='^[1-9][0-9]*$'
if [[ ! "$TOP" =~ $top_re ]]; then
  fail "invalid --top value (must be a positive integer): $TOP"
fi

if [[ -z "$TARGET_PATH" ]]; then
  fail "--path must not be empty"
fi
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

if (( DRY_RUN )); then
  echo "Dry-Run: No system changes performed."
  exit 0
fi

emit_records() {
  if find "$root_abs" -maxdepth 0 -printf '' >/dev/null 2>&1; then
    find "$root_abs" -type f -printf '%s\t%P\0' 2>/dev/null || true
  else
    local file rel sz root_prefix
    root_prefix="${root_abs%/}/"
    while IFS= read -r -d '' file; do
      rel="${file#"$root_prefix"}"
      if sz="$(stat -c '%s' -- "$file" 2>/dev/null || stat -f '%z' -- "$file" 2>/dev/null)"; then
        printf '%s\t%s\0' "$sz" "$rel"
      fi
    done < <(find "$root_abs" -type f -print0 2>/dev/null || true)
  fi
}

sizes=()
paths=()
count=0

while IFS= read -r -d '' record; do
  sz="${record%%$'\t'*}"
  rel="${record#*$'\t'}"
  sizes+=("$sz")
  paths+=("$rel")
  count=$(( count + 1 ))
  if (( count >= TOP )); then
    break
  fi
done < <(emit_records | LC_ALL=C sort -z -t $'\t' -k1,1nr -k2,2)

if (( ${#sizes[@]} == 0 )); then
  if (( JSON_OUT )); then
    printf '[]\n'
  else
    echo "No files found."
  fi
  exit 0
fi

sizes_mb=()
while IFS= read -r mb_val; do
  sizes_mb+=("$mb_val")
done < <(printf '%s\n' "${sizes[@]}" | LC_ALL=C awk '{ printf "%.2f\n", $1 / 1048576 }')

if (( JSON_OUT )); then
  printf '['
  for (( i = 0; i < ${#sizes[@]}; i++ )); do
    if (( i > 0 )); then
      printf ','
    fi
    esc_path="$(json_escape "${paths[i]}")"
    printf '{"size_bytes":%s,"size_mb":%s,"path":"%s"}' "${sizes[i]}" "${sizes_mb[i]}" "$esc_path"
  done
  printf ']\n'
  exit 0
fi

printf '%12s  %9s  %s\n' "SIZE_BYTES" "SIZE_MB" "PATH"
for (( i = 0; i < ${#sizes[@]}; i++ )); do
  printf '%12s  %9s  %s\n' "${sizes[i]}" "${sizes_mb[i]}" "${paths[i]}"
done
