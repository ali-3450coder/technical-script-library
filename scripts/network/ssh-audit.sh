#!/usr/bin/env bash
# Audits SSH server configuration and client private key permissions without modifying anything.
# Ders   : lessons/3-sysadmin/23-uzak-yonetim.md
# Rehber : reference/network.md
# Kart   : scripts/network/ssh-audit.md
set -euo pipefail
PATH="${PATH}:/usr/sbin:/sbin"

usage() {
  cat <<'USAGE'
Usage: ssh-audit.sh [--ssh-dir DIR] [--config FILE] [--json | --dry-run]

  --ssh-dir DIR   Client .ssh directory to inspect (default: $HOME/.ssh)
  --config FILE   Path to sshd_config to audit (default: /etc/ssh/sshd_config)
  --json          Print the full audit report as compact JSON
  --dry-run       Print a dry-run notice without inspecting files or services
  -h, --help      Show this help text

Exit codes:
  0  No warnings found (info or unchecked findings do not count as warnings)
  1  One or more security warnings were found
  2  Invalid arguments, missing option values, or conflicting flags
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

get_octal_mode() {
  local target="$1" m=""
  if m="$(stat -c %a -- "$target" 2>/dev/null)" && [[ "$m" =~ ^[0-7]{3,4}$ ]]; then
    printf '%s' "$m"
    return 0
  fi
  if m="$(stat -f %Lp -- "$target" 2>/dev/null)" && [[ "$m" =~ ^[0-7]{3,4}$ ]]; then
    printf '%s' "$m"
    return 0
  fi
  return 1
}

SSH_DIR="${HOME:-}/.ssh"
CONFIG_PATH="/etc/ssh/sshd_config"
CONFIG_SET=0
JSON_OUT=0
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --ssh-dir)
      [[ $# -ge 2 ]] || fail "--ssh-dir requires a directory path"
      SSH_DIR="$2"
      shift
      ;;
    --config)
      [[ $# -ge 2 ]] || fail "--config requires a file path"
      CONFIG_PATH="$2"
      CONFIG_SET=1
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
if [[ -z "$SSH_DIR" ]]; then
  fail "--ssh-dir cannot be empty"
fi
if [[ -z "$CONFIG_PATH" ]]; then
  fail "--config cannot be empty"
fi

if (( DRY_RUN )); then
  echo "Dry-Run: No system changes performed."
  exit 0
fi

finding_scopes=()
finding_checks=()
finding_statuses=()
finding_details=()

add_finding() {
  finding_scopes+=("$1")
  finding_checks+=("$2")
  finding_statuses+=("$3")
  finding_details+=("$4")
}

SEEN_PASS=""
SEEN_ROOT=""
SEEN_PUBKEY=""
INCLUDE_UNREADABLE=0

parse_sshd_config() {
  local cfg_file="$1"
  local depth="${2:-0}"
  if (( depth > 4 )); then
    return 0
  fi

  local base_dir
  base_dir="$(dirname -- "$cfg_file")"
  local dir_re='^([A-Za-z][A-Za-z0-9_-]*)([[:space:]]*=[[:space:]]*|[[:space:]]+)(.+)$'
  local line key val tok pat full_pat inc

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ -z "$line" || "$line" == \#* ]] && continue

    if [[ ! "$line" =~ $dir_re ]]; then
      continue
    fi
    key="${BASH_REMATCH[1],,}"
    val="${BASH_REMATCH[3]}"
    val="${val%"${val##*[![:space:]]}"}"

    # Stop at Match blocks: directives after Match are conditional, not global.
    if [[ "$key" == "match" ]]; then
      break
    fi

    if [[ "$key" == "include" ]]; then
      local -a raw_pats=()
      read -r -a raw_pats <<<"$val"
      for pat in "${raw_pats[@]}"; do
        pat="${pat#\"}"
        pat="${pat%\"}"
        pat="${pat#\'}"
        pat="${pat%\'}"
        [[ -n "$pat" ]] || continue
        if [[ "$pat" == /* ]]; then
          full_pat="$pat"
        else
          full_pat="${base_dir}/${pat}"
        fi
        local matched_list=""
        matched_list="$(compgen -G "$full_pat" 2>/dev/null | LC_ALL=C sort || true)"
        if [[ -n "$matched_list" ]]; then
          while IFS= read -r inc; do
            [[ -n "$inc" && -f "$inc" ]] || continue
            if [[ -r "$inc" ]]; then
              parse_sshd_config "$inc" "$(( depth + 1 ))"
            else
              INCLUDE_UNREADABLE=1
            fi
          done <<<"$matched_list"
        fi
      done
      continue
    fi

    # OpenSSH uses first-match-wins semantics.
    val="${val#\"}"
    val="${val%\"}"
    val="${val#\'}"
    val="${val%\'}"
    read -r tok _ <<<"$val"
    tok="${tok,,}"

    # First match wins, so nothing after an unreadable Include can be trusted.
    case "$key" in
      passwordauthentication)
        (( INCLUDE_UNREADABLE )) || [[ -n "$SEEN_PASS" ]] || SEEN_PASS="$tok"
        ;;
      permitrootlogin)
        (( INCLUDE_UNREADABLE )) || [[ -n "$SEEN_ROOT" ]] || SEEN_ROOT="$tok"
        ;;
      pubkeyauthentication)
        (( INCLUDE_UNREADABLE )) || [[ -n "$SEEN_PUBKEY" ]] || SEEN_PUBKEY="$tok"
        ;;
    esac
  done <"$cfg_file"
}

emit_server_directives() {
  # 1. PasswordAuthentication
  if [[ -n "$SEEN_PASS" ]]; then
    if [[ "$SEEN_PASS" == "no" ]]; then
      add_finding "server" "PasswordAuthentication" "ok" "PasswordAuthentication is disabled (no)."
    else
      add_finding "server" "PasswordAuthentication" "warn" "PasswordAuthentication is '${SEEN_PASS}'; disable password authentication after verifying key login."
    fi
  elif (( INCLUDE_UNREADABLE )); then
    add_finding "server" "PasswordAuthentication" "unchecked" "PasswordAuthentication not set before an unreadable Include file."
  else
    add_finding "server" "PasswordAuthentication" "warn" "PasswordAuthentication is not set (OpenSSH defaults to yes)."
  fi

  # 2. PermitRootLogin
  if [[ -n "$SEEN_ROOT" ]]; then
    case "$SEEN_ROOT" in
      no)
        add_finding "server" "PermitRootLogin" "ok" "PermitRootLogin is disabled (no)."
        ;;
      prohibit-password|without-password|forced-commands-only)
        add_finding "server" "PermitRootLogin" "info" "PermitRootLogin is '${SEEN_ROOT}' (password login disabled for root)."
        ;;
      *)
        add_finding "server" "PermitRootLogin" "warn" "PermitRootLogin is '${SEEN_ROOT}'; set to no or prohibit-password."
        ;;
    esac
  elif (( INCLUDE_UNREADABLE )); then
    add_finding "server" "PermitRootLogin" "unchecked" "PermitRootLogin not set before an unreadable Include file."
  else
    add_finding "server" "PermitRootLogin" "info" "PermitRootLogin is not set (OpenSSH defaults to prohibit-password)."
  fi

  # 3. PubkeyAuthentication
  if [[ -n "$SEEN_PUBKEY" ]]; then
    if [[ "$SEEN_PUBKEY" == "yes" ]]; then
      add_finding "server" "PubkeyAuthentication" "ok" "PubkeyAuthentication is enabled (yes)."
    else
      add_finding "server" "PubkeyAuthentication" "warn" "PubkeyAuthentication is '${SEEN_PUBKEY}'; enable public key authentication."
    fi
  elif (( INCLUDE_UNREADABLE )); then
    add_finding "server" "PubkeyAuthentication" "unchecked" "PubkeyAuthentication not set before an unreadable Include file."
  else
    add_finding "server" "PubkeyAuthentication" "ok" "PubkeyAuthentication is not set (OpenSSH defaults to yes)."
  fi
}

# --- Server Audit ---
server_checked_via_t=0
if (( ! CONFIG_SET )) && command -v sshd >/dev/null 2>&1; then
  sshd_t_out=""
  if sshd_t_out="$(sshd -T 2>/dev/null)" && [[ -n "$sshd_t_out" ]]; then
    while read -r t_key t_val _; do
      t_key="${t_key,,}"
      t_val="${t_val,,}"
      case "$t_key" in
        passwordauthentication) SEEN_PASS="$t_val" ;;
        permitrootlogin)        SEEN_ROOT="$t_val" ;;
        pubkeyauthentication)   SEEN_PUBKEY="$t_val" ;;
      esac
    done <<<"$sshd_t_out"
    emit_server_directives
    server_checked_via_t=1
  fi
fi

if (( ! server_checked_via_t )); then
  if [[ ! -e "$CONFIG_PATH" ]]; then
    if (( ! CONFIG_SET )) && command -v sshd >/dev/null 2>&1; then
      add_finding "server" "ssh_server" "unchecked" "sshd is installed, but ${CONFIG_PATH} was not found and sshd -T requires elevated privileges."
    else
      add_finding "server" "ssh_server" "info" "SSH server not installed."
    fi
  elif [[ ! -f "$CONFIG_PATH" ]]; then
    add_finding "server" "ssh_server" "unchecked" "Expected file at ${CONFIG_PATH}, found non-regular file."
  elif [[ ! -r "$CONFIG_PATH" ]]; then
    add_finding "server" "PasswordAuthentication" "unchecked" "Cannot read ${CONFIG_PATH}: permission denied."
    add_finding "server" "PermitRootLogin" "unchecked" "Cannot read ${CONFIG_PATH}: permission denied."
    add_finding "server" "PubkeyAuthentication" "unchecked" "Cannot read ${CONFIG_PATH}: permission denied."
  else
    parse_sshd_config "$CONFIG_PATH" 0
    emit_server_directives
  fi
fi

# --- Client .ssh Audit ---
if [[ ! -e "$SSH_DIR" ]]; then
  add_finding "client" "ssh_dir" "info" "Client .ssh directory not found: ${SSH_DIR}"
elif [[ ! -d "$SSH_DIR" ]]; then
  add_finding "client" "ssh_dir" "warn" "Expected a directory at ${SSH_DIR}, found non-directory."
else
  dir_mode=""
  if dir_mode="$(get_octal_mode "$SSH_DIR")"; then
    if (( (8#$dir_mode & 8#077) != 0 )); then
      add_finding "client" "ssh_dir" "warn" "Directory ${SSH_DIR} has mode ${dir_mode}; restrict with chmod 700."
    else
      add_finding "client" "ssh_dir" "ok" "Directory ${SSH_DIR} has mode ${dir_mode}."
    fi
  else
    add_finding "client" "ssh_dir" "unchecked" "Cannot read permissions of ${SSH_DIR}."
  fi

  if [[ ! -r "$SSH_DIR" || ! -x "$SSH_DIR" ]]; then
    add_finding "client" "private_keys" "unchecked" "Cannot list ${SSH_DIR}: permission denied."
  else
    key_count=0
    priv_re='^-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----$'
    shopt -s nullglob dotglob
    entries=("$SSH_DIR"/*)
    shopt -u nullglob dotglob

    sorted_entries=()
    if (( ${#entries[@]} > 0 )); then
      while IFS= read -r item; do
        [[ -n "$item" ]] && sorted_entries+=("$item")
      done < <(printf '%s\n' "${entries[@]}" | LC_ALL=C sort)
    fi

    if (( ${#sorted_entries[@]} > 0 )); then
      for entry in "${sorted_entries[@]}"; do
        [[ -f "$entry" ]] || continue
        base="$(basename -- "$entry")"
        case "$base" in
          *.pub|known_hosts|known_hosts.old|config|authorized_keys|authorized_keys2|environment|rc)
            continue
            ;;
        esac

        is_key=0
        if [[ "$base" == id_* ]]; then
          is_key=1
        elif [[ -r "$entry" ]]; then
          first_line=""
          IFS= read -r first_line <"$entry" || true
          first_line="${first_line%$'\r'}"
          if [[ "$first_line" =~ $priv_re ]]; then
            is_key=1
          fi
          first_line=""
        else
          add_finding "client" "key:${base}" "unchecked" "Cannot read ${base}: permission denied."
          continue
        fi

        if (( is_key )); then
          key_count=$(( key_count + 1 ))
          key_mode=""
          if key_mode="$(get_octal_mode "$entry")"; then
            if (( (8#$key_mode & 8#077) != 0 )); then
              add_finding "client" "key:${base}" "warn" "Private key ${base} has mode ${key_mode}; restrict with chmod 600."
            else
              add_finding "client" "key:${base}" "ok" "Private key ${base} has mode ${key_mode}."
            fi
          else
            add_finding "client" "key:${base}" "unchecked" "Cannot read permissions of private key ${base}."
          fi
        fi
      done
    fi

    if (( key_count == 0 )); then
      add_finding "client" "private_keys" "info" "No private key files found in ${SSH_DIR}."
    fi
  fi
fi

warn_count=0
unchecked_count=0
total="${#finding_statuses[@]}"
for (( i = 0; i < total; i++ )); do
  case "${finding_statuses[i]}" in
    warn)      warn_count=$(( warn_count + 1 )) ;;
    unchecked) unchecked_count=$(( unchecked_count + 1 )) ;;
  esac
done

overall_status="ok"
if (( warn_count > 0 )); then
  overall_status="warn"
fi

if (( JSON_OUT )); then
  printf '{"status":"%s","warn_count":%s,"unchecked_count":%s,"findings":[' \
    "$overall_status" "$warn_count" "$unchecked_count"
  for (( i = 0; i < total; i++ )); do
    if (( i > 0 )); then
      printf ','
    fi
    esc_scope="$(json_escape "${finding_scopes[i]}")"
    esc_check="$(json_escape "${finding_checks[i]}")"
    esc_status="$(json_escape "${finding_statuses[i]}")"
    esc_detail="$(json_escape "${finding_details[i]}")"
    printf '{"scope":"%s","check":"%s","status":"%s","detail":"%s"}' \
      "$esc_scope" "$esc_check" "$esc_status" "$esc_detail"
  done
  printf ']}\n'
else
  printf '%-8s %-24s %-10s %s\n' SCOPE CHECK STATUS DETAIL
  for (( i = 0; i < total; i++ )); do
    printf '%-8s %-24s %-10s %s\n' \
      "${finding_scopes[i]}" "${finding_checks[i]}" "${finding_statuses[i]}" "${finding_details[i]}"
  done
fi

if (( warn_count > 0 )); then
  exit 1
fi
exit 0
