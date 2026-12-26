#!/usr/bin/env bash
# Reports the operating system and free space on /.
# Ders   : lessons/3-sysadmin/17-sistem-sagligi.md
# Rehber : reference/system.md
# Kart   : scripts/system/system-health.md
set -euo pipefail
IFS=$'\n\t'

usage() {
  cat <<'USAGE'
Usage: system-health.sh [--json | --dry-run]

  --json      Print the health snapshot as JSON
  --dry-run   Print a dry-run notice without querying the system
  -h, --help  Show this help text

Exit codes:
  0  Success
  1  Failed to read system metrics
  2  Invalid arguments or usage
USAGE
}

fail() {
  echo "Error: $1" >&2
  exit 2
}

json_escape() {
  local s="$1"
  local bs='\' esc_bs='\\'
  local dq='"' esc_dq='\"'
  s="${s//$bs/$esc_bs}"
  s="${s//$dq/$esc_dq}"
  s="${s//$'\b'/\\b}"
  s="${s//$'\f'/\\f}"
  s="${s//$'\n'/\\n}"
  s="${s//$'\r'/\\r}"
  s="${s//$'\t'/\\t}"
  if [[ "$s" == *[[:cntrl:]]* ]]; then
    local out="" i ch code
    for (( i = 0; i < ${#s}; i++ )); do
      ch="${s:i:1}"
      if [[ "$ch" == [[:cntrl:]] ]]; then
        LC_ALL=C printf -v code '%d' "'$ch"
        printf -v ch '\\u%04x' "$code"
      fi
      out+="$ch"
    done
    s="$out"
  fi
  printf '%s' "$s"
}

DRY_RUN=0
JSON_OUT=0

while [[ $# -gt 0 ]]; do
  case "$1" in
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

if (( JSON_OUT && DRY_RUN )); then fail "use either --json or --dry-run"; fi

if (( DRY_RUN )); then
  echo "Dry-Run: No system changes performed."
  exit 0
fi

ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
os_name="$(uname -srm)"
df_out="$(LC_ALL=C df -P -h /)"
root_free="$(awk 'NR==2 {print $4}' <<<"$df_out")"
if [[ -z "$root_free" ]]; then
  echo "Error: could not read free space for /." >&2
  exit 1
fi

if (( JSON_OUT )); then
  esc_os="$(json_escape "$os_name")"
  esc_free="$(json_escape "$root_free")"
  printf '{"timestamp":"%s","os":"%s","root_free":"%s"}\n' "$ts" "$esc_os" "$esc_free"
else
  printf 'Timestamp : %s\nOS        : %s\nRoot Free : %s\n' "$ts" "$os_name" "$root_free"
fi
