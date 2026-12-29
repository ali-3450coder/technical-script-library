#!/usr/bin/env bash
# Summarizes disk health, partitions and free space. Read-only.
# Ders   : lessons/5-hardware/38-disk-sagligi-bolum.md
# Rehber : reference/hardware.md
# Kart   : scripts/hardware/disk-health.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: disk-health.sh [--warn-percent N] [--json]

  --warn-percent N  Used space percentage that raises a warning (default: 90)
  --json            Print one JSON object with status and disks
  -h, --help        Show this help text

Health needs root and smartctl (package: smartmontools). Values that cannot be
read are "unchecked", never "ok". Serial numbers are never printed.

Exit codes:
  0  No problem
  1  Runtime error
  2  Invalid usage
  3  Warning found
  4  Something could not be checked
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

WARN=90
JSON_OUT=0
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

command -v lsblk >/dev/null 2>&1 || fail "lsblk not found (package: util-linux)." 1

# Reads one KEY="value" pair from an lsblk -P line.
field() {
  local rest="${2#*"$1"=\"}"
  [[ "$rest" != "$2" ]] || return 0
  rest="${rest%%\"*}"
  rest="${rest%"${rest##*[![:space:]]}"}"
  printf '%s' "$rest"
}

to_gb() {
  LC_ALL=C awk -v b="$1" 'BEGIN { printf "%.1f", b / 1073741824 }'
}

read_health() {
  local out code=0
  if ! command -v smartctl >/dev/null 2>&1; then
    printf 'unchecked'
    return 0
  fi
  out="$(LC_ALL=C smartctl -H "/dev/$1" 2>/dev/null)" || code=$?
  # The exit code is a bit mask: 8 failing disk, 16 attribute under threshold;
  # 1, 2 and 4 mean that the disk could not be read properly.
  if (( code & 24 )); then
    printf 'warning'
  elif (( (code & 7) == 0 )) && [[ "$out" == *PASSED* || "$out" == *"Health Status: OK"* ]]; then
    printf 'ok'
  else
    printf 'unchecked'
  fi
}

if ! list="$(lsblk -dn -P -b -o TYPE,NAME,ROTA,TRAN,SIZE,VENDOR,MODEL 2>/dev/null)"; then
  fail "disks could not be read." 1
fi

usage_re=' ([0-9]+) +([0-9]+)% '
overall="ok"
json_disks=""
text=""
count=0
while IFS= read -r line; do
  [[ "$(field TYPE "$line")" == disk ]] || continue
  name="$(field ' NAME' "$line")"
  size="$(field SIZE "$line")"
  case "$name" in zram*|ram*|loop*|"") continue ;; esac
  [[ "$size" =~ ^[1-9][0-9]*$ ]] || continue
  count=$(( count + 1 ))
  model="$(field MODEL "$line")"
  bus="$(field TRAN "$line")"
  identity="$(field VENDOR "$line") $model"
  type="SSD"
  if [[ "$(field ROTA "$line")" == 1 ]]; then type="HDD"; fi
  virtual=0
  case "$name" in vd*|xvd*) virtual=1 ;; esac
  case "$identity" in *Virtual*|*VBOX*|*QEMU*|*VMware*) virtual=1 ;; esac
  if (( virtual )); then
    type="virtual"
    health="unchecked"
  else
    health="$(read_health "$name")"
  fi

  status="$health"
  parts_json=""
  parts_text=""
  seen=" "
  while IFS= read -r mount; do
    # lsblk writes unusual characters as \xNN.
    mount="$(printf '%b' "$mount")"
    [[ "$mount" == /* && "$seen" != *" $mount "* ]] || continue
    seen+="$mount "
    usage_line="$(LC_ALL=C df -P -B1 -- "$mount" 2>/dev/null | tail -n 1)" || continue
    [[ "$usage_line" =~ $usage_re ]] || continue
    used="${BASH_REMATCH[2]}"
    free_gb="$(to_gb "${BASH_REMATCH[1]}")"
    # Read-only images such as snaps are always full.
    if (( used >= WARN )) && [[ "$mount" != /snap/* ]]; then status="warning"; fi
    parts_json+="${parts_json:+,}{\"mount\":\"$(json_escape "$mount")\",\"used_percent\":$used,\"free_gb\":$free_gb}"
    parts_text+="  $mount $used% used, $free_gb GB free"$'\n'
  done < <(lsblk -nr -o MOUNTPOINT "/dev/$name" 2>/dev/null || true)

  if [[ "$status" == warning ]]; then
    overall="warning"
  elif [[ "$status" == unchecked && "$overall" == ok ]]; then
    overall="unchecked"
  fi
  size_gb="$(to_gb "$size")"
  json_disks+="${json_disks:+,}{\"disk\":\"$name\",\"model\":\"$(json_escape "${model:-unknown}")\",\"type\":\"$type\",\"bus\":\"${bus:-unknown}\",\"size_gb\":$size_gb,\"health\":\"$health\",\"partitions\":[$parts_json],\"status\":\"$status\"}"
  text+="Disk $name: ${model:-unknown}"$'\n'
  text+="  Type        : $type (${bus:-unknown}), $size_gb GB"$'\n'
  text+="  Health      : $health"$'\n'
  text+="$parts_text"
  text+="  Status      : $status"$'\n\n'
done <<<"$list"
(( count > 0 )) || overall="unchecked"

if (( JSON_OUT )); then
  printf '{"status":"%s","disks":[%s]}\n' "$overall" "$json_disks"
else
  (( count > 0 )) || echo "No disk could be checked."
  printf '%s' "$text"
  echo "Overall: $overall"
  if [[ "$overall" == unchecked ]]; then
    echo "Health needs root, smartctl and a physical disk."
  fi
fi
case "$overall" in
  warning) exit 3 ;;
  unchecked) exit 4 ;;
esac
