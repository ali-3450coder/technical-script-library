#!/usr/bin/env bash
# Summarizes battery wear in one line. Read-only.
# Ders   : lessons/5-hardware/39-guc-pil-sicaklik.md
# Rehber : reference/hardware.md
# Kart   : scripts/hardware/battery-report.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: battery-report.sh [--warn-percent N] [--json]

  --warn-percent N  Wear percentage that raises a warning (default: 30)
  --json            Print one JSON object with status and batteries
  -h, --help        Show this help text

Exit codes:
  0  No problem
  1  Runtime error
  2  Invalid usage
  3  Wear at or over the limit
  4  Wear could not be checked
  5  No battery
USAGE
}

fail() {
  echo "Error: $1" >&2
  exit "${2:-2}"
}

WARN=30
JSON_OUT=0
# The tests point this to a fake folder.
POWER_DIR="${POWER_SUPPLY_DIR:-/sys/class/power_supply}"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --warn-percent)
      [[ $# -ge 2 ]] || fail "--warn-percent needs a number"
      WARN="$2"
      shift
      ;;
    --json) JSON_OUT=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done
if [[ ! "$WARN" =~ ^[1-9][0-9]{0,2}$ ]] || (( WARN > 100 )); then fail "--warn-percent must be between 1 and 100: $WARN"; fi

read_text() {
  local value=""
  { IFS= read -r value <"$1"; } 2>/dev/null || true
  printf '%s' "$value"
}

# Prints a positive number, or nothing when the value is missing or zero.
read_number() {
  local value
  value="$(read_text "$1")"
  if [[ "$value" =~ ^[1-9][0-9]*$ ]]; then printf '%s' "$value"; fi
}

overall="ok"
json=""
count=0
for dir in "$POWER_DIR"/*; do
  [[ "$(read_text "$dir/type")" == Battery ]] || continue
  # Wireless mice and keyboards report their batteries with the Device scope.
  [[ "$(read_text "$dir/scope")" != Device ]] || continue
  count=$(( count + 1 ))
  unit="mWh"
  design="$(read_number "$dir/energy_full_design")"
  full="$(read_number "$dir/energy_full")"
  if [[ -z "$design" || -z "$full" ]]; then
    unit="mAh"
    design="$(read_number "$dir/charge_full_design")"
    full="$(read_number "$dir/charge_full")"
  fi
  cycles="$(read_number "$dir/cycle_count")"
  wear=""
  status="unchecked"
  if [[ -n "$design" && -n "$full" ]]; then
    read -r wear status < <(LC_ALL=C awk -v d="$design" -v f="$full" -v w="$WARN" 'BEGIN {
      x = 100 * (1 - f / d); if (x < 0) x = 0
      x = sprintf("%.1f", x); sub(/\.0$/, "", x)
      print x, (x + 0 >= w + 0 ? "warning" : "ok") }')
  fi
  # The kernel reports micro units.
  if [[ -n "$design" ]]; then design=$(( design / 1000 )); fi
  if [[ -n "$full" ]]; then full=$(( full / 1000 )); fi
  if [[ "$status" == warning ]]; then
    overall="warning"
  elif [[ "$status" == unchecked && "$overall" == ok ]]; then
    overall="unchecked"
  fi
  if (( JSON_OUT )); then
    none='"unchecked"'
    json+="${json:+,}{\"battery\":$count,\"design\":${design:-$none},\"full\":${full:-$none},\"unit\":\"$unit\",\"wear_percent\":${wear:-$none},\"cycles\":${cycles:-$none},\"status\":\"$status\"}"
  else
    echo "Battery $count: wear ${wear:-unchecked}${wear:+%}, full ${full:-unchecked} / design ${design:-unchecked} $unit, cycles ${cycles:-unchecked}, status $status"
  fi
done
(( count > 0 )) || overall="no-battery"

if (( JSON_OUT )); then
  printf '{"status":"%s","batteries":[%s]}\n' "$overall" "$json"
elif (( count == 0 )); then
  echo "No battery found."
fi
case "$overall" in
  warning) exit 3 ;;
  unchecked) exit 4 ;;
  no-battery) exit 5 ;;
esac
