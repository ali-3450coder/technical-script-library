#!/usr/bin/env bash
# Lists listening TCP ports with their processes; can stop the process that holds a port.
# Ders   : dersler/2-guvenlik/13-acik-portlar.md
# Rehber : rehber/ag-ve-port.md
# Kart   : scripts/linux/network/open_ports.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: open_ports.sh [--port N] [--json]
       open_ports.sh --port N --close [--dry-run | --yes]

  --port N    Show only this port
  --close     Stop the process that listens on --port, after confirmation
  --dry-run   With --close: show what would be stopped, change nothing
  --yes       With --close: do not ask
  --json      Print the list as JSON
USAGE
}
fail() { echo "Error: $1" >&2; exit 2; }

PORT="" CLOSE=0 DRY_RUN=0 YES=0 JSON=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --port) [[ $# -ge 2 ]] || fail "--port needs a number"; PORT="$2"; shift ;;
    --close) CLOSE=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --yes) YES=1 ;;
    --json) JSON=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done
if [[ -n "$PORT" ]]; then
  [[ "$PORT" =~ ^[1-9][0-9]{0,4}$ ]] && (( PORT <= 65535 )) || fail "invalid port: $PORT"
fi
(( CLOSE )) && [[ -z "$PORT" ]] && fail "--close requires --port"
(( CLOSE && JSON )) && fail "use either --close or --json"
command -v ss >/dev/null || fail "ss not found (package: iproute2)"

# Each row: port, address, pid, process. The pid is '-' when it belongs to another user.
raw="$(ss -Htlnp)"
rows=()
while read -r _ _ _ local _ info; do
  [[ -n "$local" ]] || continue
  port="${local##*:}" addr="${local%:*}"
  [[ -z "$PORT" || "$port" == "$PORT" ]] || continue
  found=0
  while [[ "$info" =~ \"([^\"]*)\",pid=([0-9]+) ]]; do
    rows+=("$port"$'\t'"$addr"$'\t'"${BASH_REMATCH[2]}"$'\t'"${BASH_REMATCH[1]}")
    info="${info#*"${BASH_REMATCH[0]}"}" found=1
  done
  (( found )) || rows+=("$port"$'\t'"$addr"$'\t-\t-')
done <<<"$raw"

if (( ${#rows[@]} )); then mapfile -t rows < <(printf '%s\n' "${rows[@]}" | sort -t$'\t' -k1,1n -k2 -u); fi

if (( JSON )); then
  sep=""
  printf '['
  for row in ${rows[@]+"${rows[@]}"}; do
    IFS=$'\t' read -r port addr pid name <<<"$row"
    [[ "$pid" == "-" ]] && pid=null
    name="${name//\\/\\\\}"
    printf '%s{"port":%s,"address":"%s","pid":%s,"process":"%s"}' "$sep" "$port" "$addr" "$pid" "$name"
    sep=","
  done
  printf ']\n'
  exit 0
fi

if (( ${#rows[@]} == 0 )); then echo "No listening TCP port found."; exit 0; fi

if (( ! CLOSE )); then
  printf '%-7s %-28s %-8s %s\n' PORT ADDRESS PID PROCESS
  for row in "${rows[@]}"; do
    IFS=$'\t' read -r port addr pid name <<<"$row"
    printf '%-7s %-28s %-8s %s\n' "$port" "$addr" "$pid" "$name"
  done
  exit 0
fi

status=0 seen=" "
for row in "${rows[@]}"; do
  IFS=$'\t' read -r _ _ pid name <<<"$row"
  [[ "$seen" == *" $pid "* ]] && continue
  seen+="$pid "
  if [[ "$pid" == "-" ]]; then
    echo "Refused: the owner of port $PORT belongs to another user. Inspect it with sudo." >&2; status=1; continue
  fi
  if [[ "$pid" == "1" || "$name" == systemd* || "$name" == sshd* ]]; then
    echo "Refused: $name (PID $pid) is a system process. Manage it with systemctl or a firewall rule." >&2; status=1; continue
  fi
  if (( DRY_RUN )); then echo "Dry-Run: would stop $name (PID $pid) on port $PORT."; continue; fi
  if (( ! YES )); then
    read -r -p "Stop $name (PID $pid) on port $PORT? [y/N] " answer || answer=""
    [[ "$answer" == [yY] ]] || { echo "Cancelled."; continue; }
  fi
  kill -TERM "$pid"
  echo "Sent TERM to $name (PID $pid)."
done
exit "$status"
