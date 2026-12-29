#!/usr/bin/env bash
# Lists connected PCI and USB devices that have no driver. Read-only.
# Ders   : lessons/5-hardware/40-aygit-surucu.md
# Rehber : reference/hardware.md
# Kart   : scripts/hardware/device-problems.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: device-problems.sh [--json]

  --json      Print one JSON object with status, unchecked and devices
  -h, --help  Show this help text

Linux has no problem code like Windows. A device without a driver is only a
possible problem: some devices do not need one.

Exit codes:
  0  No problem
  1  Runtime error
  2  Invalid usage
  3  Possible problem found
  4  Devices could not be checked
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

JSON_OUT=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --json) JSON_OUT=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done

# The tests point this to a fake folder.
BUS_DIR="${SYSFS_BUS_DIR:-/sys/bus}"
SEP=$'\x1f'
devices=()
unchecked=()
buses=0

read_text() {
  local value=""
  { IFS= read -r value <"$1"; } 2>/dev/null || true
  printf '%s' "$value"
}

if [[ -d "$BUS_DIR/pci/devices" ]]; then
  buses=$(( buses + 1 ))
  for dir in "$BUS_DIR"/pci/devices/*; do
    [[ -e "$dir/vendor" && ! -e "$dir/driver" ]] || continue
    # Memory, bridge, base system and signal controllers often need no driver.
    case "$(read_text "$dir/class")" in 0x05*|0x06*|0x08*|0x11*) continue ;; esac
    vendor="$(read_text "$dir/vendor")"
    device="$(read_text "$dir/device")"
    name=""
    if command -v lspci >/dev/null 2>&1; then
      name="$(lspci -s "${dir##*/}" 2>/dev/null | head -n 1 | cut -d ' ' -f 2-)" || name=""
    fi
    devices+=("pci$SEP${vendor#0x}:${device#0x}$SEP${name:-unknown}")
  done
  command -v lspci >/dev/null 2>&1 || unchecked+=("PCI names (lspci not found, package: pciutils)")
else
  unchecked+=("PCI devices")
fi

if [[ -d "$BUS_DIR/usb/devices" ]]; then
  buses=$(( buses + 1 ))
  # Names with a colon are the interfaces of a device; drivers bind to these.
  for dir in "$BUS_DIR"/usb/devices/*:*; do
    [[ -e "$dir/bInterfaceClass" && ! -e "$dir/driver" ]] || continue
    parent="${dir%:*}"
    name="$(read_text "$parent/product")"
    devices+=("usb$SEP$(read_text "$parent/idVendor"):$(read_text "$parent/idProduct")$SEP${name:-unknown}")
  done
else
  unchecked+=("USB devices")
fi

if (( ${#devices[@]} )); then
  mapfile -t devices < <(printf '%s\n' "${devices[@]}" | LC_ALL=C sort -u)
fi
status="ok"
if (( ${#devices[@]} )); then
  status="problem"
elif (( buses < 2 )); then
  # A missing bus was not checked, so do not call the result clean.
  status="unchecked"
fi

if (( JSON_OUT )); then
  sep=""
  printf '{"status":"%s","unchecked":[' "$status"
  for item in ${unchecked[@]+"${unchecked[@]}"}; do
    printf '%s"%s"' "$sep" "$(json_escape "$item")"
    sep=","
  done
  sep=""
  printf '],"devices":['
  for item in ${devices[@]+"${devices[@]}"}; do
    IFS="$SEP" read -r bus id name <<<"$item"
    printf '%s{"bus":"%s","id":"%s","name":"%s","meaning":"no driver"}' "$sep" "$bus" "$(json_escape "$id")" "$(json_escape "$name")"
    sep=","
  done
  printf ']}\n'
else
  for item in ${unchecked[@]+"${unchecked[@]}"}; do echo "Unchecked: $item"; done
  if (( ${#devices[@]} )); then
    printf '%-5s %-10s %s\n' BUS ID NAME
    for item in "${devices[@]}"; do
      IFS="$SEP" read -r bus id name <<<"$item"
      printf '%-5s %-10s %s\n' "$bus" "$id" "$name"
    done
    printf '\n%s connected devices have no driver. This is a possible problem, not a certain one.\n' "${#devices[@]}"
    echo "First step: search the ID, then check: sudo dmesg | grep -i firmware"
  elif [[ "$status" == ok ]]; then
    echo "No device problem found."
  fi
fi
case "$status" in
  problem) exit 3 ;;
  unchecked) exit 4 ;;
esac
