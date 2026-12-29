#!/usr/bin/env bash
# Reports failed logon attempts and totals them by account. Read-only.
# Ders   : lessons/2-security/15-gunluk-kayitlari.md
# Rehber : reference/system.md
# Kart   : scripts/security/failed-logons.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: sudo failed-logons.sh [--hours N] [--top N] [--json]

  --hours N   How many hours to look back, 1 to 8760 (default: 24)
  --top N     How many of the newest attempts to print (default: 20)
  --json      Print one JSON object with hours, total, accounts and attempts
  -h, --help  Show this help text

Reads failed SSH, sudo, su and console logons from the systemd journal.
Totals and JSON always cover every attempt.

Exit codes:
  0  Success (also when nothing is found)
  1  Missing privilege or read error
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

HOURS=24
TOP=20
JSON_OUT=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --hours)
      [[ $# -ge 2 ]] || fail "--hours needs a number"
      HOURS="$2"
      shift
      ;;
    --top)
      [[ $# -ge 2 ]] || fail "--top needs a number"
      TOP="$2"
      shift
      ;;
    --json) JSON_OUT=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done
if [[ ! "$HOURS" =~ ^[1-9][0-9]{0,3}$ ]] || (( HOURS > 8760 )); then fail "--hours must be between 1 and 8760: $HOURS"; fi
[[ "$TOP" =~ ^[1-9][0-9]{0,8}$ ]] || fail "--top must be 1 or more: $TOP"

command -v journalctl >/dev/null 2>&1 || fail "journalctl not found." 1
# Without privilege journalctl silently shows only your own records.
groups=" $(id -nG) "
if [[ "$(id -u)" != "0" && "$groups" != *" systemd-journal "* && "$groups" != *" adm "* ]]; then
  fail "the system journal needs root. Run with sudo." 1
fi

if ! log="$(LC_ALL=C journalctl -q --no-pager -o short-iso --since "-${HOURS}h" \
  -t sshd -t sshd-session -t sudo -t su -t login 2>&1)"; then
  fail "the journal could not be read: ${log%%$'\n'*}" 1
fi

# Each row: time, account, source separated by a tab. The greedy match keeps the
# last " from ", so a crafted user name cannot fake the source address.
rows="$(sed -nE \
  -e 's/^([^ ]+) [^ ]+ sshd[^ ]*: Failed (password|keyboard-interactive\/pam) for (invalid user )?(.*) from ([^ ]+) port [0-9]+.*$/\1\t\4\t\5/p' \
  -e 's/^([^ ]+) [^ ]+ (sudo|su|login)[^ ]*: pam_unix\([^)]*:auth\): authentication failure;.* user=([^ ]+) *$/\1\t\3\tlocal (\2)/p' \
  <<<"$log" | sed 's/\t\t/\tunknown\t/' | LC_ALL=C sort -r)"

total=0
accounts=""
if [[ -n "$rows" ]]; then
  total="$(wc -l <<<"$rows")"
  total="${total//[[:space:]]/}"
  accounts="$(cut -f 2 <<<"$rows" | LC_ALL=C sort | uniq -c | LC_ALL=C sort -k1,1nr -k2 | sed -E 's/^ *([0-9]+) /\1\t/')"
fi

if (( JSON_OUT )); then
  printf '{"hours":%s,"total":%s,"accounts":[' "$HOURS" "$total"
  sep=""
  if (( total )); then
    while IFS=$'\t' read -r count account; do
      printf '%s{"count":%s,"account":"%s"}' "$sep" "$count" "$(json_escape "$account")"
      sep=","
    done <<<"$accounts"
  fi
  printf '],"attempts":['
  sep=""
  if (( total )); then
    while IFS=$'\t' read -r when account source; do
      printf '%s{"time":"%s","account":"%s","source":"%s"}' "$sep" "$when" "$(json_escape "$account")" "$(json_escape "$source")"
      sep=","
    done <<<"$rows"
  fi
  printf ']}\n'
  exit 0
fi

if (( total == 0 )); then
  echo "No failed logon recorded in the last $HOURS hours."
  exit 0
fi
printf '%s failed logons in the last %s hours.\n\n' "$total" "$HOURS"
printf '%-7s %s\n' COUNT ACCOUNT
while IFS=$'\t' read -r count account; do
  printf '%-7s %s\n' "$count" "$account"
done <<<"$accounts"
printf '\n%-26s %-20s %s\n' TIME ACCOUNT SOURCE
shown=0
while IFS=$'\t' read -r when account source; do
  (( shown < TOP )) || break
  printf '%-26s %-20s %s\n' "$when" "$account" "$source"
  shown=$(( shown + 1 ))
done <<<"$rows"
