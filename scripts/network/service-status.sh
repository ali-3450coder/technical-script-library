#!/usr/bin/env bash
# Reports the HTTP status and response time of web addresses.
# Ders   : lessons/4-workflow/28-json-api.md
# Rehber : reference/network.md
# Kart   : scripts/network/service-status.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: service-status.sh [--timeout SECONDS] [--json] ADDRESS...

  --timeout N  Time limit for each address in seconds, 1 to 300 (default: 10)
  --json       Print the results as a JSON array
  -h, --help   Show this help text

Sends one GET request to each address and follows up to 5 redirects. An address
without a scheme is tried with https.

Exit codes:
  0  Every address answered with 2xx or 3xx
  1  At least one address failed, or curl is missing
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

TIMEOUT=10
JSON_OUT=0
addresses=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --timeout)
      [[ $# -ge 2 ]] || fail "--timeout needs a number"
      TIMEOUT="$2"
      shift
      ;;
    --json) JSON_OUT=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) fail "unknown argument: $1" ;;
    *) addresses+=("$1") ;;
  esac
  shift
done
(( ${#addresses[@]} )) || fail "give at least one address"
if [[ ! "$TIMEOUT" =~ ^[1-9][0-9]{0,2}$ ]] || (( TIMEOUT > 300 )); then fail "--timeout must be between 1 and 300: $TIMEOUT"; fi
address_re='^[Hh][Tt][Tt][Pp][Ss]?://[^/[:space:]]+[^[:space:]]*$'
for (( i = 0; i < ${#addresses[@]}; i++ )); do
  [[ "${addresses[i]}" == *://* ]] || addresses[i]="https://${addresses[i]}"
  [[ "${addresses[i]}" =~ $address_re ]] || fail "not a valid http or https address: ${addresses[i]}"
done
command -v curl >/dev/null 2>&1 || fail "curl not found." 1

failed=0
sep=""
if (( JSON_OUT )); then
  printf '['
else
  printf '%-6s %-7s %-8s %-8s %s\n' OK STATUS TIME_MS ERROR URL
fi
for address in "${addresses[@]}"; do
  exit_code=0
  out="$(LC_ALL=C curl -q -s -g -L --max-redirs 5 --proto '=http,https' --proto-redir '=http,https' \
    --max-time "$TIMEOUT" -A service-status -o /dev/null -w '%{http_code} %{time_total}' -- "$address")" || exit_code=$?
  read -r code seconds <<<"$out"
  time_ms="$(LC_ALL=C awk -v s="${seconds:-0}" 'BEGIN { printf "%d", s * 1000 }')"
  case "$exit_code" in
    0) problem="" ;;
    6) problem="dns" ;;
    7) problem="connect" ;;
    28) problem="timeout" ;;
    35|51|58|60|77|83) problem="tls" ;;
    *) problem="other" ;;
  esac
  if [[ -n "$problem" || ! "$code" =~ ^[1-9][0-9][0-9]$ ]]; then code=""; fi
  ok=false
  if [[ "$code" == [23]?? ]]; then ok=true; else failed=$(( failed + 1 )); fi
  if (( JSON_OUT )); then
    problem_json="null"
    if [[ -n "$problem" ]]; then problem_json="\"$problem\""; fi
    printf '%s{"ok":%s,"status":%s,"time_ms":%s,"error":%s,"url":"%s"}' "$sep" "$ok" "${code:-null}" \
      "$time_ms" "$problem_json" "$(json_escape "$address")"
    sep=","
  else
    printf '%-6s %-7s %-8s %-8s %s\n' "$ok" "${code:--}" "$time_ms" "${problem:--}" "$address"
  fi
done
if (( JSON_OUT )); then
  printf ']\n'
else
  printf '\n%s of %s addresses are up.\n' "$(( ${#addresses[@]} - failed ))" "${#addresses[@]}"
fi
(( failed == 0 )) || exit 1
