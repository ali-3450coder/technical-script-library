#!/usr/bin/env bash
# Runs a 5-layer read-only network diagnostic (interface, gateway, DNS, TCP, HTTP).
# Ders   : lessons/3-sysadmin/20-ag-teshisi.md
# Rehber : reference/network.md
# Kart   : scripts/network/net-diagnose.md
set -euo pipefail
PATH="${PATH}:/usr/sbin:/sbin"

usage() {
  cat <<'USAGE'
Usage: net-diagnose.sh [--host HOST] [--port N] [--scheme http|https]
                       [--timeout N] [--json | --dry-run]

  --host HOST        Target hostname or IP address (default: example.com)
  --port N           Target TCP/HTTP port, 1-65535 (default: 443)
  --scheme SCHEME    HTTP scheme for Layer 5: http or https (default: https)
  --timeout N        Per-layer timeout in seconds, 1-60 (default: 5)
  --json             Print the full diagnostic report as compact JSON
  --dry-run          Print a dry-run notice without performing network checks
  -h, --help         Show this help text

Exit codes:
  0  All required layers succeeded (gateway ICMP warning is allowed)
  1  One or more layers failed (first failed layer is reported)
  2  Invalid arguments, out-of-range values, or conflicting flags
USAGE
}

fail() {
  echo "Error: $1" >&2
  exit 2
}

json_escape() {
  local s="$1"
  if [[ "$s" != *'"'* && "$s" != *'\'* && "$s" != *[[:cntrl:]]* ]]; then
    printf '%s' "$s"
    return 0
  fi
  local out="" i ch code
  for (( i = 0; i < ${#s}; i++ )); do
    ch="${s:i:1}"
    case "$ch" in
      '\')   out+='\\' ;;
      '"')   out+='\"' ;;
      $'\b') out+='\b' ;;
      $'\f') out+='\f' ;;
      $'\n') out+='\n' ;;
      $'\r') out+='\r' ;;
      $'\t') out+='\t' ;;
      [[:cntrl:]])
        LC_ALL=C printf -v code '%d' "'$ch"
        printf -v ch '\\u%04x' "$code"
        out+="$ch"
        ;;
      *)     out+="$ch" ;;
    esac
  done
  printf '%s' "$out"
}

is_ipv4() {
  local h="$1" o1 o2 o3 o4
  local re='^([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})\.([0-9]{1,3})$'
  if [[ ! "$h" =~ $re ]]; then
    return 1
  fi
  o1="${BASH_REMATCH[1]}"
  o2="${BASH_REMATCH[2]}"
  o3="${BASH_REMATCH[3]}"
  o4="${BASH_REMATCH[4]}"
  (( 10#$o1 <= 255 && 10#$o2 <= 255 && 10#$o3 <= 255 && 10#$o4 <= 255 ))
}

is_ipv6() {
  local h="$1"
  local re='^[0-9A-Fa-f:]+$'
  [[ "$h" == *:* && "$h" != *:::* && "$h" =~ $re ]]
}

is_valid_host() {
  local h="$1"
  [[ -n "$h" && "$h" != -* && ${#h} -le 253 ]] || return 1
  if is_ipv4 "$h" || is_ipv6 "$h"; then
    return 0
  fi
  local re='^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*\.?$'
  [[ "$h" =~ $re ]]
}

now_ms() {
  local ts
  ts="$(date +%s%3N 2>/dev/null || true)"
  if [[ "$ts" =~ ^[0-9]+$ ]]; then
    printf '%s' "$ts"
  else
    printf '%s000' "$(date +%s)"
  fi
}

elapsed_ms() {
  local start="$1" end="$2" diff
  diff=$(( end - start ))
  if (( diff < 0 )); then
    diff=0
  fi
  printf '%s' "$diff"
}

run_with_timeout() {
  local secs="$1"
  shift
  if command -v timeout >/dev/null 2>&1; then
    timeout "$secs" "$@"
  else
    "$@"
  fi
}

status_label() {
  case "$1" in
    ok)   printf 'OK' ;;
    warn) printf 'WARN' ;;
    fail) printf 'FAIL' ;;
    skip) printf 'SKIP' ;;
    *)    printf '%s' "$1" ;;
  esac
}

HOST="example.com"
PORT="443"
SCHEME="https"
TIMEOUT="5"
JSON_OUT=0
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --host)
      [[ $# -ge 2 ]] || fail "--host requires a hostname or IP address"
      HOST="$2"
      shift
      ;;
    --port)
      [[ $# -ge 2 ]] || fail "--port requires an integer (1-65535)"
      PORT="$2"
      shift
      ;;
    --scheme)
      [[ $# -ge 2 ]] || fail "--scheme requires http or https"
      SCHEME="$2"
      shift
      ;;
    --timeout)
      [[ $# -ge 2 ]] || fail "--timeout requires an integer (1-60)"
      TIMEOUT="$2"
      shift
      ;;
    --json) JSON_OUT=1 ;;
    --dry-run) DRY_RUN=1 ;;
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

if (( JSON_OUT && DRY_RUN )); then
  fail "use either --json or --dry-run"
fi

if ! is_valid_host "$HOST"; then
  fail "invalid --host value: $HOST"
fi

port_re='^[1-9][0-9]{0,4}$'
if [[ ! "$PORT" =~ $port_re ]] || (( PORT > 65535 )); then
  fail "invalid --port value (must be 1-65535): $PORT"
fi

if [[ "$SCHEME" != "http" && "$SCHEME" != "https" ]]; then
  fail "invalid --scheme value (must be http or https): $SCHEME"
fi

timeout_re='^[1-9][0-9]?$'
if [[ ! "$TIMEOUT" =~ $timeout_re ]] || (( TIMEOUT > 60 )); then
  fail "invalid --timeout value (must be 1-60): $TIMEOUT"
fi

if (( DRY_RUN )); then
  echo "Dry-Run: No system changes performed."
  exit 0
fi

step_layers=()
step_names=()
step_statuses=()
step_durations=()
step_details=()

record_step() {
  step_layers+=("$1")
  step_names+=("$2")
  step_statuses+=("$3")
  step_durations+=("$4")
  step_details+=("$5")
}

# Layer 1: Interface
t0="$(now_ms)"
local_ip=""
gw=""
if command -v ip >/dev/null 2>&1; then
  gw="$(ip route show default 2>/dev/null | awk '{for (i=1; i<=NF; i++) if ($i == "via") {print $(i+1); exit}}' || true)"
  local_ip="$(ip -o -4 addr show up scope global 2>/dev/null | awk '$2 != "lo" {sub(/\/.*/, "", $4); if ($4 !~ /^169\.254\./) {print $4; exit}}' || true)"
  if [[ -z "$local_ip" ]]; then
    local_ip="$(ip -o -6 addr show up scope global 2>/dev/null | awk '{sub(/\/.*/, "", $4); print $4; exit}' || true)"
  fi
elif command -v ipconfig >/dev/null 2>&1; then
  ipcfg="$(ipconfig 2>/dev/null | tr -d '\r' || true)"
  local_ip="$(awk '
    /IPv4/ {
      if (match($0, /([0-9]{1,3}\.){3}[0-9]{1,3}/)) {
        ip = substr($0, RSTART, RLENGTH)
        if (ip !~ /^127\./ && ip !~ /^169\.254\./) { print ip; exit }
      }
    }
  ' <<<"$ipcfg")"
  gw="$(awk '
    /Gateway|Ge/ {
      if (match($0, /([0-9]{1,3}\.){3}[0-9]{1,3}/)) {
        g = substr($0, RSTART, RLENGTH)
        if (g != "0.0.0.0") { print g; exit }
      }
    }
  ' <<<"$ipcfg")"
elif command -v ifconfig >/dev/null 2>&1; then
  local_ip="$(ifconfig 2>/dev/null | awk '
    $1 == "inet" {
      ip = $2
      sub(/^addr:/, "", ip)
      if (ip !~ /^127\./ && ip !~ /^169\.254\./) { print ip; exit }
    }
  ' || true)"
fi
t1="$(now_ms)"
dur="$(elapsed_ms "$t0" "$t1")"
if [[ -n "$local_ip" ]]; then
  if [[ -n "$gw" ]]; then
    record_step 1 "interface" "ok" "$dur" "IP ${local_ip}, Gateway ${gw}."
  else
    record_step 1 "interface" "ok" "$dur" "IP ${local_ip} (no default gateway)."
  fi
else
  record_step 1 "interface" "fail" "$dur" "No active network interface with a valid IP address."
fi

# Layer 2: Gateway
t0="$(now_ms)"
if [[ -z "$gw" ]]; then
  t1="$(now_ms)"
  record_step 2 "gateway" "skip" "$(elapsed_ms "$t0" "$t1")" "No default gateway available."
elif command -v ping >/dev/null 2>&1; then
  ping_ok=0
  if [[ "${OSTYPE:-}" == msys* || "${OSTYPE:-}" == cygwin* ]]; then
    if ping -n 1 -w "$(( TIMEOUT * 1000 ))" "$gw" >/dev/null 2>&1; then
      ping_ok=1
    fi
  else
    if ping -c 1 -W "$TIMEOUT" "$gw" >/dev/null 2>&1; then
      ping_ok=1
    fi
  fi
  t1="$(now_ms)"
  dur="$(elapsed_ms "$t0" "$t1")"
  if (( ping_ok )); then
    record_step 2 "gateway" "ok" "$dur" "Gateway ${gw} replied to ICMP ping."
  else
    record_step 2 "gateway" "warn" "$dur" "Gateway ${gw} did not reply to ICMP ping; continuing."
  fi
else
  t1="$(now_ms)"
  record_step 2 "gateway" "warn" "$(elapsed_ms "$t0" "$t1")" "ping command not found; skipping ICMP check and continuing."
fi

# Layer 3: DNS
t0="$(now_ms)"
resolved_ip=""
candidates=()
if is_ipv4 "$HOST" || is_ipv6 "$HOST"; then
  resolved_ip="$HOST"
  candidates=("$HOST")
  t1="$(now_ms)"
  record_step 3 "dns" "ok" "$(elapsed_ms "$t0" "$t1")" "Literal IP address ${HOST}."
else
  if command -v getent >/dev/null 2>&1; then
    dns_out="$(run_with_timeout "$TIMEOUT" getent ahosts "$HOST" 2>/dev/null || true)"
    # A host may have IPv6 records while this machine has no IPv6 route, so keep
    # up to two IPv4 addresses and one IPv6 address as TCP candidates.
    while IFS= read -r addr; do
      candidates+=("$addr")
    done < <(awk '
      NF && !seen[$1]++ {
        if ($1 ~ /:/) { if (!six) six = $1 }
        else if (n4 < 2) { n4++; print $1 }
      }
      END { if (six) print six }
    ' <<<"$dns_out")
    resolved_ip="${candidates[0]:-}"
  elif command -v nslookup >/dev/null 2>&1; then
    dns_out="$(run_with_timeout "$TIMEOUT" nslookup "$HOST" 2>/dev/null | tr -d '\r' || true)"
    resolved_ip="$(awk '
      /^Name:/ { seen = 1; next }
      seen && /Address/ {
        if (match($0, /([0-9]{1,3}\.){3}[0-9]{1,3}/)) {
          print substr($0, RSTART, RLENGTH)
          exit
        }
      }
    ' <<<"$dns_out")"
  elif command -v host >/dev/null 2>&1; then
    dns_out="$(run_with_timeout "$TIMEOUT" host -W "$TIMEOUT" "$HOST" 2>/dev/null || true)"
    resolved_ip="$(awk '/has (IPv6 )?address/ {print $NF; exit}' <<<"$dns_out")"
  fi
  t1="$(now_ms)"
  dur="$(elapsed_ms "$t0" "$t1")"
  if [[ -n "$resolved_ip" ]]; then
    if (( ${#candidates[@]} == 0 )); then
      candidates=("$resolved_ip")
    fi
    printf -v shown '%s, ' "${candidates[@]}"
    record_step 3 "dns" "ok" "$dur" "Resolved ${HOST} to ${shown%, }."
  else
    record_step 3 "dns" "fail" "$dur" "DNS resolution failed."
  fi
fi

# Layer 4: TCP
t0="$(now_ms)"
tcp_status="skip"
if [[ -z "$resolved_ip" ]]; then
  t1="$(now_ms)"
  record_step 4 "tcp" "skip" "$(elapsed_ms "$t0" "$t1")" "Skipped because DNS resolution failed."
else
  tcp_rc=1
  # Share the layer time limit between the candidate addresses.
  tcp_left="$TIMEOUT"
  tcp_tries="${#candidates[@]}"
  for resolved_ip in "${candidates[@]}"; do
    if is_ipv6 "$resolved_ip"; then
      tcp_display="[${resolved_ip}]"
    else
      tcp_display="$resolved_ip"
    fi
    tcp_limit=$(( tcp_left / tcp_tries ))
    (( tcp_limit >= 1 )) || tcp_limit=1
    tcp_rc=0
    run_with_timeout "$tcp_limit" bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "$resolved_ip" "$PORT" >/dev/null 2>&1 || tcp_rc=$?
    if (( tcp_rc == 0 )); then
      break
    fi
    tcp_left=$(( tcp_left - tcp_limit ))
    tcp_tries=$(( tcp_tries - 1 ))
  done
  t1="$(now_ms)"
  dur="$(elapsed_ms "$t0" "$t1")"
  if (( tcp_rc == 0 )); then
    tcp_status="ok"
    record_step 4 "tcp" "ok" "$dur" "Connected to ${tcp_display}:${PORT}."
  elif (( tcp_rc == 124 )); then
    tcp_status="fail"
    record_step 4 "tcp" "fail" "$dur" "TCP connection to ${tcp_display}:${PORT} timed out after ${tcp_limit}s."
  else
    tcp_status="fail"
    record_step 4 "tcp" "fail" "$dur" "TCP connection to ${tcp_display}:${PORT} failed."
  fi
fi

# Layer 5: HTTP
t0="$(now_ms)"
if [[ -z "$resolved_ip" || "$tcp_status" != "ok" ]]; then
  t1="$(now_ms)"
  record_step 5 "http" "skip" "$(elapsed_ms "$t0" "$t1")" "Skipped because previous layer failed."
else
  if is_ipv6 "$HOST"; then
    url_host="[${HOST}]"
  else
    url_host="$HOST"
  fi
  url="${SCHEME}://${url_host}:${PORT}/"
  if ! command -v curl >/dev/null 2>&1; then
    t1="$(now_ms)"
    record_step 5 "http" "fail" "$(elapsed_ms "$t0" "$t1")" "curl command not found."
  else
    http_rc=0
    http_code="$(curl -sS -I -m "$TIMEOUT" -o /dev/null -w '%{http_code}' -- "$url" 2>/dev/null)" || http_rc=$?
    t1="$(now_ms)"
    dur="$(elapsed_ms "$t0" "$t1")"
    http_re='^[1-5][0-9]{2}$'
    if [[ "$http_code" =~ $http_re ]]; then
      record_step 5 "http" "ok" "$dur" "HTTP ${http_code} from ${url}."
    else
      record_step 5 "http" "fail" "$dur" "HTTP request to ${url} failed (curl exit ${http_rc})."
    fi
  fi
fi

# Verdict and summary
failed_layer=""
has_warn=0
for (( i = 0; i < ${#step_statuses[@]}; i++ )); do
  if [[ -z "$failed_layer" && "${step_statuses[i]}" == "fail" ]]; then
    failed_layer="${step_names[i]}"
  fi
  if [[ "${step_statuses[i]}" == "warn" ]]; then
    has_warn=1
  fi
done

if [[ -z "$failed_layer" ]]; then
  overall_status="ok"
  if (( has_warn )); then
    summary="All required layers succeeded (gateway ICMP ping warned); connection is healthy."
  else
    summary="All 5 layers succeeded; connection is healthy."
  fi
else
  overall_status="fail"
  case "$failed_layer" in
    interface) summary="First failed layer: interface. Check Wi-Fi, cable, airplane mode, or router." ;;
    gateway)   summary="First failed layer: gateway. Check local network connection, router, or VPN." ;;
    dns)       summary="First failed layer: dns. Check DNS server settings, VPN, or hostname spelling." ;;
    tcp)       summary="First failed layer: tcp. Check whether the remote port is listening or blocked by a firewall." ;;
    http)      summary="First failed layer: http. Check proxy settings, system clock/TLS certificate, or web server status." ;;
    *)         summary="First failed layer: ${failed_layer}. Inspect network configuration." ;;
  esac
fi

if (( JSON_OUT )); then
  esc_target="$(json_escape "$HOST")"
  esc_scheme="$(json_escape "$SCHEME")"
  esc_summary="$(json_escape "$summary")"
  if [[ -z "$failed_layer" ]]; then
    failed_json="null"
  else
    esc_failed="$(json_escape "$failed_layer")"
    failed_json="\"${esc_failed}\""
  fi
  printf '{"target":"%s","port":%s,"scheme":"%s","status":"%s","failed_layer":%s,"summary":"%s","steps":[' \
    "$esc_target" "$PORT" "$esc_scheme" "$overall_status" "$failed_json" "$esc_summary"
  for (( i = 0; i < ${#step_layers[@]}; i++ )); do
    if (( i > 0 )); then
      printf ','
    fi
    esc_name="$(json_escape "${step_names[i]}")"
    esc_status="$(json_escape "${step_statuses[i]}")"
    esc_detail="$(json_escape "${step_details[i]}")"
    printf '{"layer":%s,"name":"%s","status":"%s","duration_ms":%s,"detail":"%s"}' \
      "${step_layers[i]}" "$esc_name" "$esc_status" "${step_durations[i]}" "$esc_detail"
  done
  printf ']}\n'
else
  for (( i = 0; i < ${#step_layers[@]}; i++ )); do
    lbl="$(status_label "${step_statuses[i]}")"
    printf '%s. %-9s [%-4s] %5s ms  %s\n' \
      "${step_layers[i]}" "${step_names[i]}" "$lbl" "${step_durations[i]}" "${step_details[i]}"
  done
  printf 'Summary: %s\n' "$summary"
fi

if [[ "$overall_status" != "ok" ]]; then
  exit 1
fi
exit 0
