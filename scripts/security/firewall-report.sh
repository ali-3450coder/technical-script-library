#!/usr/bin/env bash
# Lists the firewall rules that allow inbound connections. Read-only.
# Ders   : lessons/2-security/14-guvenlik-duvari.md
# Rehber : reference/network.md
# Kart   : scripts/security/firewall-report.md
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: sudo firewall-report.sh [--open-only] [--json]

  --open-only  Show only rules that accept connections from any address
  --json       Print one JSON object with tool, active, notes and rules
  -h, --help   Show this help text

Reads ufw when it is active, otherwise nftables, otherwise iptables (IPv4).

Exit codes:
  0  Success
  1  Missing privilege, no supported firewall tool, or read error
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

OPEN_ONLY=0
JSON_OUT=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --open-only) OPEN_ONLY=1 ;;
    --json) JSON_OUT=1 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
  shift
done

[[ "$(id -u)" == "0" ]] || fail "firewall rules need root. Run with sudo." 1

SEP=$'\x1f'
rules=()
notes=()
tool=""
active=false

# Arguments: protocol, port, source, name. An empty source means any address.
add_rule() {
  local open=false source="${3:-any}"
  case "$source" in
    any|0.0.0.0/0|::/0)
      source="any"
      open=true
      ;;
  esac
  if (( OPEN_ONLY )) && [[ "$open" == false ]]; then return 0; fi
  rules+=("$open$SEP${1:-any}$SEP${2:-any}$SEP$source$SEP$4")
}

read_ufw() {
  local line to from proto port
  # Columns are separated by at least two spaces.
  local rule_re='^(.*[^ ])  +(ALLOW|LIMIT)( IN)?  +(.*[^ ]) *$'
  while IFS= read -r line; do
    [[ "$line" =~ $rule_re ]] || continue
    to="${BASH_REMATCH[1]}"
    from="${BASH_REMATCH[4]%%  *}"
    port="${to% (v6)}"
    proto="any"
    if [[ "$port" == */tcp || "$port" == */udp ]]; then
      proto="${port##*/}"
      port="${port%/*}"
    fi
    if [[ "$port" == Anywhere ]]; then port="any"; fi
    if [[ "$from" == Anywhere* ]]; then from="any"; fi
    add_rule "$proto" "$port" "$from" "$to"
  done <<<"$1"
}

read_nft() {
  local line proto port source in_input=0 found_chain=0
  local port_re='(tcp|udp) dport (\{[^}]*\}|[^ ]+)'
  local source_re='saddr (\{[^}]*\}|!= [^ ]+|[^ ]+)'
  local loopback_re='iif(name)? "?lo"?( |$)'
  while IFS= read -r line; do
    line="${line#"${line%%[![:space:]]*}"}"
    case "$line" in
      chain\ *)
        in_input=0
        continue
        ;;
      *"hook input"*)
        in_input=1
        found_chain=1
        if [[ "$line" == *"policy accept"* ]]; then
          notes+=("WARNING: an input chain accepts everything that no rule drops (policy accept).")
        fi
        continue
        ;;
    esac
    (( in_input )) || continue
    if [[ " $line" == *" jump "* || " $line" == *" goto "* ]]; then
      notes+=("Note: also check the chain in this rule: $line")
      continue
    fi
    [[ " $line " == *" accept "* ]] || continue
    proto=""
    port=""
    source=""
    if [[ "$line" =~ $port_re ]]; then
      proto="${BASH_REMATCH[1]}"
      port="${BASH_REMATCH[2]}"
    fi
    if [[ "$line" =~ $source_re ]]; then source="${BASH_REMATCH[1]}"; fi
    # Loopback and reply traffic rules do not open the machine to other hosts.
    if [[ "$line" =~ $loopback_re ]]; then source="loopback"; fi
    if [[ "$line" == *established* && "$line" != *new* ]]; then source="replies"; fi
    add_rule "$proto" "$port" "$source" "$line"
  done <<<"$1"
  if (( ! found_chain )); then active=false; fi
}

read_iptables() {
  local line proto port source
  local target_re=' -j (ACCEPT|DROP|REJECT|LOG)( |$)'
  local proto_re=' -p ([^ ]+)'
  local port_re=' --dports? ([^ ]+)'
  local source_re='(! )?-s ([^ ]+)'
  while IFS= read -r line; do
    if [[ "$line" == "-P INPUT ACCEPT" ]]; then
      notes+=("WARNING: INPUT accepts everything that no rule drops (policy ACCEPT).")
      continue
    fi
    [[ "$line" == "-A INPUT "* ]] || continue
    if [[ ! "$line" =~ $target_re ]]; then
      notes+=("Note: also check the chain in this rule: $line")
      continue
    fi
    [[ "${BASH_REMATCH[1]}" == ACCEPT ]] || continue
    proto=""
    port=""
    source=""
    if [[ "$line" =~ $proto_re ]]; then proto="${BASH_REMATCH[1]}"; fi
    if [[ "$line" =~ $port_re ]]; then port="${BASH_REMATCH[1]}"; fi
    if [[ "$line" =~ $source_re ]]; then source="${BASH_REMATCH[1]}${BASH_REMATCH[2]}"; fi
    if [[ "$line" == *" -i lo "* ]]; then source="loopback"; fi
    if [[ "$line" == *ESTABLISHED* && "$line" != *NEW* ]]; then source="replies"; fi
    add_rule "$proto" "$port" "$source" "$line"
  done <<<"$1"
  # With no rule and an open policy there is effectively no firewall.
  if [[ "$1" != *"-A INPUT "* && "$1" == *"-P INPUT ACCEPT"* ]]; then active=false; fi
}

output=""
if command -v ufw >/dev/null 2>&1 && output="$(LC_ALL=C ufw status 2>/dev/null)" && [[ "$output" == *"Status: active"* ]]; then
  tool="ufw"
  active=true
  read_ufw "$output"
elif command -v nft >/dev/null 2>&1 && output="$(nft list ruleset 2>/dev/null)"; then
  tool="nftables"
  active=true
  read_nft "$output"
elif command -v iptables >/dev/null 2>&1 && output="$(iptables -S INPUT 2>/dev/null)"; then
  tool="iptables"
  active=true
  read_iptables "$output"
else
  fail "no readable firewall tool found (ufw, nft or iptables)." 1
fi

if (( ${#rules[@]} )); then
  mapfile -t rules < <(printf '%s\n' "${rules[@]}" | LC_ALL=C sort -t "$SEP" -k1,1r -k2)
fi

if (( JSON_OUT )); then
  sep=""
  printf '{"tool":"%s","active":%s,"notes":[' "$tool" "$active"
  for note in ${notes[@]+"${notes[@]}"}; do
    printf '%s"%s"' "$sep" "$(json_escape "$note")"
    sep=","
  done
  sep=""
  printf '],"rules":['
  for rule in ${rules[@]+"${rules[@]}"}; do
    IFS="$SEP" read -r open proto port source name <<<"$rule"
    printf '%s{"open":%s,"protocol":"%s","port":"%s","source":"%s","name":"%s"}' "$sep" "$open" \
      "$(json_escape "$proto")" "$(json_escape "$port")" "$(json_escape "$source")" "$(json_escape "$name")"
    sep=","
  done
  printf ']}\n'
  exit 0
fi

if [[ "$active" == false ]]; then
  echo "WARNING: no active inbound firewall was found ($tool)."
else
  echo "Firewall: $tool"
fi
for note in ${notes[@]+"${notes[@]}"}; do echo "$note"; done
echo
if (( ${#rules[@]} == 0 )); then
  echo "No matching inbound allow rule found."
  exit 0
fi
open_count=0
printf '%-6s %-9s %-18s %-20s %s\n' OPEN PROTOCOL PORT SOURCE NAME
for rule in "${rules[@]}"; do
  IFS="$SEP" read -r open proto port source name <<<"$rule"
  if [[ "$open" == true ]]; then open_count=$(( open_count + 1 )); fi
  printf '%-6s %-9s %-18s %-20s %s\n' "$open" "$proto" "$port" "$source" "$name"
done
printf '\n%s inbound allow rules, %s open to any address.\n' "${#rules[@]}" "$open_count"
