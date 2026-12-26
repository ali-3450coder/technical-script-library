#!/usr/bin/env bash
# Reports administrator-privileged accounts (UID 0 and sudo/wheel/admin group members).
# Ders   : lessons/2-security/11-kullanici-izin.md
# Rehber : reference/processes.md
# Kart   : scripts/security/admin-report.md
set -euo pipefail
PATH="${PATH}:/usr/sbin:/sbin"

usage() {
  cat <<'USAGE'
Usage: admin-report.sh [--json | --dry-run]

  --json      Print the administrator account list as JSON
  --dry-run   Print a dry-run notice without querying the system
  -h, --help  Show this help text

Exit codes:
  0  Success
  1  Failed to read system account databases
  2  Invalid arguments or usage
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

DRY_RUN=0
JSON_OUT=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    --json) JSON_OUT=1 ;;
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

if (( DRY_RUN )); then
  echo "Dry-Run: No system changes performed."
  exit 0
fi

# Read passwd database via getent, falling back to /etc/passwd when getent is unavailable.
passwd_data=""
has_source=0
use_getent=0
if command -v getent >/dev/null 2>&1; then
  if passwd_data="$(getent passwd 2>/dev/null)"; then
    has_source=1
    use_getent=1
  fi
fi
if (( ! has_source )) && [[ -r /etc/passwd ]]; then
  passwd_data="$(</etc/passwd)"
  has_source=1
fi
if (( ! has_source )); then
  echo "Error: cannot read account database (getent unavailable and /etc/passwd unreadable)." >&2
  exit 1
fi

declare -A user_groups=()
declare -A user_primary_gid=()

add_group() {
  local user="$1" grp="$2" existing
  [[ -n "$user" ]] || return 0
  existing="${user_groups[$user]:-}"
  if [[ -z "$existing" ]]; then
    user_groups["$user"]="$grp"
  elif [[ ",${existing}," != *",${grp},"* ]]; then
    user_groups["$user"]="${existing},${grp}"
  fi
}

while IFS=: read -r uname _ uid gid _; do
  [[ -n "$uname" && "$uname" != \#* ]] || continue
  user_primary_gid["$uname"]="$gid"
  if [[ "$uid" == "0" ]]; then
    add_group "$uname" "uid0"
  fi
done <<<"$passwd_data"

for grp in sudo wheel admin; do
  gline=""
  if (( use_getent )); then
    gline="$(getent group "$grp" 2>/dev/null)" || gline=""
  elif [[ -r /etc/group ]]; then
    gline="$(awk -F: -v g="$grp" '$1 == g { print; exit }' /etc/group 2>/dev/null)" || gline=""
  fi
  [[ -n "$gline" ]] || continue

  IFS=: read -r _ _ grp_gid members <<<"$gline"
  if [[ -n "$grp_gid" ]] && (( ${#user_primary_gid[@]} > 0 )); then
    for uname in "${!user_primary_gid[@]}"; do
      if [[ "${user_primary_gid[$uname]}" == "$grp_gid" ]]; then
        add_group "$uname" "$grp"
      fi
    done
  fi
  if [[ -n "$members" ]]; then
    IFS=',' read -r -a member_list <<<"$members"
    for member in "${member_list[@]}"; do
      member="${member#"${member%%[![:space:]]*}"}"
      member="${member%"${member##*[![:space:]]}"}"
      [[ -n "$member" ]] && add_group "$member" "$grp"
    done
  fi
done

get_enabled_status() {
  local user="$1" out rest status_code
  if [[ -z "$user" || "$user" == -* ]]; then
    printf 'unknown'
    return 0
  fi
  if ! command -v passwd >/dev/null 2>&1; then
    printf 'unknown'
    return 0
  fi
  if out="$(LC_ALL=C passwd -S "$user" 2>/dev/null)"; then
    if [[ "$out" == "$user"[[:space:]]* ]]; then
      rest="${out#"$user"}"
      read -r status_code _ <<<"$rest"
    else
      read -r _ status_code _ <<<"$out"
    fi
    case "$status_code" in
      P|NP|PS) printf 'true' ;;
      L|LK)    printf 'false' ;;
      *)       printf 'unknown' ;;
    esac
  else
    printf 'unknown'
  fi
}

users=()
if (( ${#user_groups[@]} > 0 )); then
  while IFS= read -r u; do
    [[ -n "$u" ]] && users+=("$u")
  done < <(printf '%s\n' "${!user_groups[@]}" | LC_ALL=C sort)
fi

if (( JSON_OUT )); then
  sep=""
  printf '['
  if (( ${#users[@]} > 0 )); then
    for user in "${users[@]}"; do
      grp="${user_groups[$user]}"
      enabled="$(get_enabled_status "$user")"
      esc_user="$(json_escape "$user")"
      esc_grp="$(json_escape "$grp")"
      if [[ "$enabled" == "true" || "$enabled" == "false" ]]; then
        printf '%s{"name":"%s","type":"user","groups":"%s","enabled":%s}' "$sep" "$esc_user" "$esc_grp" "$enabled"
      else
        printf '%s{"name":"%s","type":"user","groups":"%s","enabled":null}' "$sep" "$esc_user" "$esc_grp"
      fi
      sep=","
    done
  fi
  printf ']\n'
  exit 0
fi

if (( ${#users[@]} == 0 )); then
  echo "No administrator accounts found."
  exit 0
fi

printf '%-20s %-8s %-20s %s\n' NAME TYPE GROUPS ENABLED
for user in "${users[@]}"; do
  grp="${user_groups[$user]}"
  enabled="$(get_enabled_status "$user")"
  printf '%-20s %-8s %-20s %s\n' "$user" "user" "$grp" "$enabled"
done
