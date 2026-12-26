#!/usr/bin/env bash
# Lists listening TCP ports with their processes; can stop the process that holds a port.
# Ders   : lessons/2-security/13-acik-portlar.md
# Rehber : reference/network.md
# Kart   : scripts/network/open-ports.md
set -euo pipefail
PATH="${PATH}:/usr/sbin:/sbin"

usage() {
  cat <<'USAGE'
Usage: open-ports.sh [--port N] [--json]
       open-ports.sh --port N --close [--dry-run | --yes]

  --port N    Show only this port
  --close     Stop the process that listens on --port, after confirmation
  --dry-run   With --close: show what would be stopped, change nothing
  --yes       With --close: do not ask
  --json      Print the list as JSON
  -h, --help  Show this help text

Exit codes:
  0    Success
  1    One or more target processes were refused or failed to stop
  2    Invalid arguments or usage
  127  Required command (ss) not found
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

PORT=""
PORT_SET=0
CLOSE=0
DRY_RUN=0
YES=0
JSON=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --port)
      [[ $# -ge 2 ]] || fail "--port needs a number"
      PORT="$2"
      PORT_SET=1
      shift
      ;;
    --close) CLOSE=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --yes) YES=1 ;;
    --json) JSON=1 ;;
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

if (( PORT_SET )); then
  if [[ ! "$PORT" =~ ^[1-9][0-9]{0,4}$ ]] || (( PORT > 65535 )); then
    fail "invalid port: $PORT"
  fi
fi
if (( CLOSE && ! PORT_SET )); then fail "--close requires --port"; fi
if (( CLOSE && JSON )); then fail "use either --close or --json"; fi
if (( DRY_RUN && ! CLOSE )); then fail "--dry-run requires --close"; fi
if (( YES && ! CLOSE )); then fail "--yes requires --close"; fi
if (( DRY_RUN && YES )); then fail "use either --dry-run or --yes"; fi

if ! command -v ss >/dev/null 2>&1; then
  echo "Error: ss not found (package: iproute2)" >&2
  exit 127
fi

# Each row: port, address, pid, process separated by ASCII unit separator (0x1f).
# The pid is '-' when it belongs to another user or the kernel.
SEP=$'\x1f'
raw="$(ss -Htlnp)"
rows=()
while read -r _ _ _ local _ info; do
  [[ -n "$local" ]] || continue
  port="${local##*:}"
  addr="${local%:*}"
  addr="${addr#[}"
  addr="${addr%]}"
  [[ "$port" =~ ^[0-9]+$ ]] || continue
  [[ -z "$PORT" || "$port" == "$PORT" ]] || continue
  found=0
  if [[ "$info" == *'users:('* ]]; then
    user_re='(",pid=([0-9]+)(,fd=[0-9]+)?\))'
    rest="${info#*'users:('}"
    rest="${rest%)}"
    while [[ "$rest" == '('*'",pid='* ]]; do
      if [[ "$rest" =~ $user_re ]]; then
        marker="${BASH_REMATCH[1]}"
        pid="${BASH_REMATCH[2]}"
        prefix="${rest%%"$marker"*}"
        name="${prefix#'("'}"
        name="${name//$SEP/ }"
        rows+=("${port}${SEP}${addr}${SEP}${pid}${SEP}${name}")
        rest="${rest#*"$marker"}"
        rest="${rest#,}"
        found=1
      else
        break
      fi
    done
  fi
  (( found )) || rows+=("${port}${SEP}${addr}${SEP}-${SEP}-")
done <<<"$raw"

if (( ${#rows[@]} )); then
  sorted="$(printf '%s\n' "${rows[@]}" | sort -t"$SEP" -k1,1n -k2,2 -k3,3n -u)"
  mapfile -t rows <<<"$sorted"
fi

if (( JSON )); then
  sep=""
  printf '['
  if (( ${#rows[@]} )); then
    for row in "${rows[@]}"; do
      IFS="$SEP" read -r port addr pid name <<<"$row"
      [[ "$port" =~ ^[0-9]+$ ]] || continue
      esc_addr="$(json_escape "$addr")"
      if [[ "$pid" == "-" ]]; then
        printf '%s{"port":%s,"address":"%s","pid":null,"process":null}' "$sep" "$port" "$esc_addr"
      else
        esc_name="$(json_escape "$name")"
        printf '%s{"port":%s,"address":"%s","pid":%s,"process":"%s"}' "$sep" "$port" "$esc_addr" "$pid" "$esc_name"
      fi
      sep=","
    done
  fi
  printf ']\n'
  exit 0
fi

if (( ${#rows[@]} == 0 )); then
  echo "No listening TCP port found."
  exit 0
fi

if (( ! CLOSE )); then
  printf '%-7s %-28s %-8s %s\n' PORT ADDRESS PID PROCESS
  for row in "${rows[@]}"; do
    IFS="$SEP" read -r port addr pid name <<<"$row"
    printf '%-7s %-28s %-8s %s\n' "$port" "$addr" "$pid" "$name"
  done
  exit 0
fi

status=0
seen=" "
for row in "${rows[@]}"; do
  IFS="$SEP" read -r _ _ pid name <<<"$row"
  [[ "$seen" == *" $pid "* ]] && continue
  seen+="$pid "
  if [[ "$pid" == "-" ]]; then
    if (( EUID == 0 )); then
      echo "Refused: port $PORT is owned by a kernel or inaccessible socket." >&2
    else
      echo "Refused: the owner of port $PORT belongs to another user. Inspect it with sudo." >&2
    fi
    status=1
    continue
  fi
  if [[ "$pid" == "1" || "$pid" == "$$" ]]; then
    echo "Refused: $name (PID $pid) is a system process. Manage it with systemctl or a firewall rule." >&2
    status=1
    continue
  fi
  case "$name" in
    systemd*|sshd*|init|dbus-daemon|NetworkManager|containerd|dockerd)
      echo "Refused: $name (PID $pid) is a system process. Manage it with systemctl or a firewall rule." >&2
      status=1
      continue
      ;;
  esac
  if (( DRY_RUN )); then
    echo "Dry-Run: would stop $name (PID $pid) on port $PORT."
    continue
  fi
  if (( ! YES )); then
    read -r -p "Stop $name (PID $pid) on port $PORT? [y/N] " answer || answer=""
    [[ "$answer" == [yY] ]] || { echo "Cancelled."; continue; }
  fi
  if [[ -r "/proc/$pid/comm" ]]; then
    live_comm=""
    IFS= read -r live_comm <"/proc/$pid/comm" || true
    if [[ -n "$live_comm" && "$live_comm" != "$name" ]]; then
      echo "Error: $name (PID $pid) exited or PID was reused before stop." >&2
      status=1
      continue
    fi
  fi
  if kill -TERM -- "$pid" 2>/dev/null; then
    echo "Sent TERM to $name (PID $pid)."
  else
    echo "Error: failed to signal $name (PID $pid)." >&2
    status=1
  fi
done
exit "$status"
