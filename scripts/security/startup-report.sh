#!/usr/bin/env bash
# Lists the programs that start automatically with Linux. Read-only.
# Ders   : lessons/2-security/12-surec-servis.md
# Rehber : reference/processes.md
# Kart   : scripts/security/startup-report.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: startup-report.sh [--source all|service|session|task] [--json]

  --source KIND  service: enabled systemd services
                 session: desktop autostart files
                 task:    enabled systemd timers and @reboot cron lines
                 all:     everything (default)
  --json         Print one JSON object with entries and skipped
  -h, --help     Show this help text

Exit codes:
  0  Success
  1  No source could be read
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

SOURCE="all"
JSON_OUT=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --source)
      [[ $# -ge 2 ]] || fail "--source needs a value"
      SOURCE="$2"
      shift
      ;;
    --json) JSON_OUT=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done
case "$SOURCE" in
  all|service|session|task) ;;
  *) fail "--source must be all, service, session or task: $SOURCE" ;;
esac

SEP=$'\x1f'
entries=()
skipped=()
read_count=0

add_entry() {
  local name="${2//$SEP/ }" command="${3//$SEP/ }"
  entries+=("$1$SEP$name$SEP${command:-unknown}")
}

skip_source() {
  skipped+=("$1")
  echo "Skipped: $1 could not be read: $2" >&2
}

# Prints the enabled units of one type, or fails when systemd does not answer.
enabled_units() {
  command -v systemctl >/dev/null 2>&1 || return 1
  systemctl list-unit-files --type="$1" --state=enabled --no-legend --no-pager 2>/dev/null
}

read_services() {
  local units unit command
  if ! units="$(enabled_units service)"; then
    skip_source service "systemd is not available"
    return 0
  fi
  read_count=$(( read_count + 1 ))
  while read -r unit _; do
    [[ -n "$unit" ]] || continue
    command=""
    # Templates such as getty@.service have no command of their own.
    if [[ "$unit" != *@.service ]]; then
      command="$(systemctl show -p ExecStart --value -- "$unit" 2>/dev/null |
        sed -n 's/^.*argv\[\]=\(.*\) ; ignore_errors=.*$/\1/p' | paste -sd ';' -)" || command=""
    fi
    add_entry service "$unit" "$command"
  done <<<"$units"
}

read_sessions() {
  local dir file name command
  read_count=$(( read_count + 1 ))
  for dir in "${XDG_CONFIG_HOME:-${HOME:-}/.config}/autostart" /etc/xdg/autostart; do
    [[ -d "$dir" ]] || continue
    if [[ ! -r "$dir" || ! -x "$dir" ]]; then
      echo "Skipped: $dir is not readable" >&2
      continue
    fi
    for file in "$dir"/*.desktop; do
      [[ -r "$file" ]] || continue
      if grep -qi '^Hidden=true' "$file"; then continue; fi
      command="$(sed -n 's/^Exec=//p' "$file" | head -n 1)"
      name="${file##*/}"
      add_entry session "${name%.desktop}" "$command"
    done
  done
}

read_tasks() {
  local units unit file line ok=0
  if units="$(enabled_units timer)"; then
    ok=1
    while read -r unit _; do
      [[ -n "$unit" ]] || continue
      add_entry task "$unit" "starts ${unit%.timer}.service"
    done <<<"$units"
  fi
  if command -v crontab >/dev/null 2>&1; then
    ok=1
    while IFS= read -r line; do
      [[ "$line" == @reboot[[:space:]]* ]] || continue
      add_entry task "crontab (user)" "${line#@reboot[[:space:]]}"
    done < <(crontab -l 2>/dev/null || true)
  fi
  for file in /etc/crontab /etc/cron.d/*; do
    [[ -f "$file" && -r "$file" ]] || continue
    ok=1
    while IFS= read -r line || [[ -n "$line" ]]; do
      [[ "$line" == @reboot[[:space:]]* ]] || continue
      add_entry task "$file" "${line#@reboot[[:space:]]}"
    done <"$file"
  done
  if (( ok )); then
    read_count=$(( read_count + 1 ))
  else
    skip_source task "neither systemd nor cron is available"
  fi
}

if [[ "$SOURCE" == all || "$SOURCE" == service ]]; then read_services; fi
if [[ "$SOURCE" == all || "$SOURCE" == session ]]; then read_sessions; fi
if [[ "$SOURCE" == all || "$SOURCE" == task ]]; then read_tasks; fi
(( read_count > 0 )) || fail "no startup source could be read." 1

if (( ${#entries[@]} )); then
  mapfile -t entries < <(printf '%s\n' "${entries[@]}" | LC_ALL=C sort)
fi

if (( JSON_OUT )); then
  sep=""
  printf '{"entries":['
  for entry in ${entries[@]+"${entries[@]}"}; do
    IFS="$SEP" read -r kind name command <<<"$entry"
    printf '%s{"source":"%s","name":"%s","command":"%s"}' "$sep" "$kind" "$(json_escape "$name")" "$(json_escape "$command")"
    sep=","
  done
  sep=""
  printf '],"skipped":['
  for kind in ${skipped[@]+"${skipped[@]}"}; do
    printf '%s"%s"' "$sep" "$kind"
    sep=","
  done
  printf ']}\n'
  exit 0
fi

if (( ${#entries[@]} == 0 )); then
  echo "No startup entry found."
  exit 0
fi
printf '%-8s %-44s %s\n' SOURCE NAME COMMAND
for entry in "${entries[@]}"; do
  IFS="$SEP" read -r kind name command <<<"$entry"
  printf '%-8s %-44s %s\n' "$kind" "$name" "$command"
done
printf '\n%s startup entries.\n' "${#entries[@]}"
