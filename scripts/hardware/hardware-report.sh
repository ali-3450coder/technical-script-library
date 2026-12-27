#!/usr/bin/env bash
# Reports a shareable, privacy-safe hardware inventory without requiring root privileges.
# Ders   : lessons/5-hardware/36-donanim-envanteri.md
# Rehber : reference/hardware.md
# Kart   : scripts/hardware/hardware-report.md
set -euo pipefail
PATH="${PATH}:/usr/sbin:/sbin"

usage() {
  cat <<'USAGE'
Usage: hardware-report.sh [--json | --dry-run]

  --json      Print the hardware inventory as compact JSON
  --dry-run   Print a dry-run notice without querying system hardware
  -h, --help  Show this help text

Privacy guarantee:
  Strictly whitelists non-identifying hardware fields. Serial numbers, UUIDs,
  hostnames, and usernames are never included in output. Unreadable fields are
  reported as "unchecked" and never guessed.

Exit codes:
  0  Success (including partial reports where restricted fields are "unchecked")
  1  Unexpected runtime error
  2  Invalid arguments or conflicting flags
USAGE
}

fail() {
  echo "Error: $1" >&2
  exit 2
}

trim() {
  local s="$1"
  s="${s%$'\r'}"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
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

json_str() {
  local esc=""
  esc="$(json_escape "$1")"
  printf '"%s"' "$esc"
}

json_num_or_str() {
  local val="$1"
  if [[ "$val" =~ ^-?[0-9]+(\.[0-9]+)?$ ]]; then
    printf '%s' "$val"
  else
    json_str "$val"
  fi
}

json_bool_or_str() {
  local val="$1"
  if [[ "$val" == "true" || "$val" == "false" ]]; then
    printf '%s' "$val"
  else
    json_str "$val"
  fi
}

read_dmi_file() {
  local path="$1" val=""
  if [[ -r "$path" ]]; then
    IFS= read -r val <"$path" || true
    val="$(trim "$val")"
    if [[ -n "$val" ]]; then
      printf '%s' "$val"
      return 0
    fi
  fi
  printf '%s' "unchecked"
}

extract_lsblk_field() {
  local line="$1" key="$2" re=""
  re="(^|[[:space:]])${key}=\"([^\"]*)\""
  if [[ "$line" =~ $re ]]; then
    printf '%s' "${BASH_REMATCH[2]}"
  fi
}

JSON_OUT=0
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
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

if (( DRY_RUN )); then
  echo "Dry-Run: No system changes performed."
  exit 0
fi

# --- 1. Virtualization ---
virt_is_virtual="unchecked"
virt_env="unchecked"

detect_virtualization() {
  local proc_ver="" proc_ver_low="" sdv="" dmi_vendor="" dmi_product="" dmi_low=""
  if [[ -r /proc/version ]]; then
    IFS= read -r proc_ver </proc/version || true
    proc_ver_low="${proc_ver,,}"
    if [[ "$proc_ver_low" == *microsoft* || "$proc_ver_low" == *wsl* ]]; then
      virt_is_virtual="true"
      virt_env="wsl"
      return 0
    fi
  fi

  if [[ -f /.dockerenv ]]; then
    virt_is_virtual="true"
    virt_env="docker"
    return 0
  fi
  if [[ -f /run/.containerenv ]]; then
    virt_is_virtual="true"
    virt_env="podman"
    return 0
  fi

  if command -v systemd-detect-virt >/dev/null 2>&1; then
    sdv="$(systemd-detect-virt 2>/dev/null || true)"
    sdv="$(trim "$sdv")"
    if [[ "$sdv" == "none" ]]; then
      virt_is_virtual="false"
      virt_env="physical"
      return 0
    elif [[ -n "$sdv" ]]; then
      virt_is_virtual="true"
      virt_env="$sdv"
      return 0
    fi
  fi

  if [[ -r /sys/class/dmi/id/sys_vendor ]]; then
    IFS= read -r dmi_vendor </sys/class/dmi/id/sys_vendor || true
  fi
  if [[ -r /sys/class/dmi/id/product_name ]]; then
    IFS= read -r dmi_product </sys/class/dmi/id/product_name || true
  fi
  dmi_low="${dmi_vendor,,} ${dmi_product,,}"
  case "$dmi_low" in
    *vmware*)
      virt_is_virtual="true"; virt_env="vmware"; return 0 ;;
    *virtualbox*|*innotek*)
      virt_is_virtual="true"; virt_env="virtualbox"; return 0 ;;
    *qemu*|*kvm*|*bochs*)
      virt_is_virtual="true"; virt_env="kvm"; return 0 ;;
    *microsoft*virtual*)
      virt_is_virtual="true"; virt_env="hyper-v"; return 0 ;;
    *xen*)
      virt_is_virtual="true"; virt_env="xen"; return 0 ;;
    *parallels*)
      virt_is_virtual="true"; virt_env="parallels"; return 0 ;;
    *virtual*|*openstack*|*amazon*ec2*|*google*compute*)
      virt_is_virtual="true"; virt_env="vm"; return 0 ;;
  esac

  if [[ -r /proc/cpuinfo ]]; then
    if grep -qE '^flags[[:space:]]*:.* hypervisor( |$)' /proc/cpuinfo 2>/dev/null; then
      virt_is_virtual="true"
      virt_env="hypervisor"
      return 0
    fi
    virt_is_virtual="false"
    virt_env="physical"
    return 0
  fi
}

detect_virtualization

# --- 2. CPU ---
cpu_name="unchecked"
cpu_cores="unchecked"
cpu_logical="unchecked"

collect_cpu() {
  local lscpu_out="" line="" val="" cps="" sockets=""
  if command -v lscpu >/dev/null 2>&1; then
    lscpu_out="$(LC_ALL=C lscpu 2>/dev/null || true)"
    if [[ -n "$lscpu_out" ]]; then
      while IFS= read -r line; do
        line="${line%$'\r'}"
        case "$line" in
          "Model name:"*)
            val="$(trim "${line#*:}")"
            [[ -n "$val" && "$val" != "-" ]] && cpu_name="$val"
            ;;
          "CPU(s):"*)
            val="$(trim "${line#*:}")"
            [[ "$val" =~ ^[0-9]+$ && "$val" -gt 0 ]] && cpu_logical="$val"
            ;;
          "Core(s) per socket:"*)
            val="$(trim "${line#*:}")"
            [[ "$val" =~ ^[0-9]+$ && "$val" -gt 0 ]] && cps="$val"
            ;;
          "Socket(s):"*)
            val="$(trim "${line#*:}")"
            [[ "$val" =~ ^[0-9]+$ && "$val" -gt 0 ]] && sockets="$val"
            ;;
        esac
      done <<<"$lscpu_out"
      if [[ -n "$cps" && -n "$sockets" ]]; then
        cpu_cores="$(( cps * sockets ))"
      elif [[ -n "$cps" ]]; then
        cpu_cores="$cps"
      fi
    fi
  fi

  if [[ -r /proc/cpuinfo ]]; then
    if [[ "$cpu_name" == "unchecked" ]]; then
      val="$(awk -F: '/^(model name|Hardware)[[:space:]]*:/ {sub(/^[[:space:]]+/, "", $2); print $2; exit}' /proc/cpuinfo 2>/dev/null || true)"
      val="$(trim "$val")"
      [[ -n "$val" ]] && cpu_name="$val"
    fi
    if [[ "$cpu_logical" == "unchecked" ]]; then
      val="$(grep -cE '^processor[[:space:]]*:' /proc/cpuinfo 2>/dev/null || true)"
      [[ "$val" =~ ^[0-9]+$ && "$val" -gt 0 ]] && cpu_logical="$val"
    fi
    if [[ "$cpu_cores" == "unchecked" ]]; then
      val="$(awk -F: '
        /^physical id[[:space:]]*:/ { gsub(/[[:space:]]/, "", $2); p = $2 }
        /^core id[[:space:]]*:/     { gsub(/[[:space:]]/, "", $2); seen[p ":" $2] = 1 }
        END { c = 0; for (k in seen) c++; if (c > 0) print c }
      ' /proc/cpuinfo 2>/dev/null || true)"
      if [[ "$val" =~ ^[0-9]+$ && "$val" -gt 0 ]]; then
        cpu_cores="$val"
      else
        val="$(awk -F: '/^cpu cores[[:space:]]*:/ { gsub(/[[:space:]]/, "", $2); print $2; exit }' /proc/cpuinfo 2>/dev/null || true)"
        [[ "$val" =~ ^[0-9]+$ && "$val" -gt 0 ]] && cpu_cores="$val"
      fi
    fi
  fi

  if [[ "$cpu_logical" == "unchecked" ]] && command -v nproc >/dev/null 2>&1; then
    val="$(nproc 2>/dev/null || true)"
    val="$(trim "$val")"
    [[ "$val" =~ ^[0-9]+$ && "$val" -gt 0 ]] && cpu_logical="$val"
  fi
}

collect_cpu

# --- 3. Memory ---
mem_total_gb="unchecked"
mem_slots_used="unchecked"
mem_slots_total="unchecked"
mem_max_cap_gb="unchecked"

collect_memory() {
  local val="" dmi_16="" dmi_17="" used_cnt="" total_cnt="" max_gb=""
  if [[ -r /proc/meminfo ]]; then
    val="$(LC_ALL=C awk '/^MemTotal:[[:space:]]+/ { if ($2+0 > 0) printf "%.2f", $2 / 1048576; exit }' /proc/meminfo 2>/dev/null || true)"
    [[ -n "$val" ]] && mem_total_gb="$val"
  fi

  # dmidecode requires root; when non-root, leave slot fields as "unchecked" (never guess).
  if [[ "$(id -u)" -eq 0 ]] && command -v dmidecode >/dev/null 2>&1; then
    dmi_16="$(LC_ALL=C dmidecode -t 16 2>/dev/null || true)"
    if [[ -n "$dmi_16" ]]; then
      total_cnt="$(LC_ALL=C awk -F: '/Number Of Devices:/ { gsub(/[[:space:]]/, "", $2); sum += $2+0 } END { if (sum > 0) print sum }' <<<"$dmi_16" 2>/dev/null || true)"
      [[ "$total_cnt" =~ ^[0-9]+$ && "$total_cnt" -gt 0 ]] && mem_slots_total="$total_cnt"

      max_gb="$(LC_ALL=C awk -F: '
        /Maximum Capacity:/ {
          val = $2
          gsub(/^[[:space:]]+|[[:space:]]+$/, "", val)
          n = split(val, parts, /[[:space:]]+/)
          if (n >= 2 && parts[1]+0 > 0) {
            if (parts[2] == "GB") sum += parts[1]+0
            else if (parts[2] == "TB") sum += (parts[1]+0) * 1024
            else if (parts[2] == "MB") sum += (parts[1]+0) / 1024
          }
        }
        END { if (sum > 0) printf "%.2f", sum }
      ' <<<"$dmi_16" 2>/dev/null || true)"
      [[ -n "$max_gb" ]] && mem_max_cap_gb="$max_gb"
    fi

    dmi_17="$(LC_ALL=C dmidecode -t 17 2>/dev/null || true)"
    if [[ -n "$dmi_17" ]]; then
      used_cnt="$(LC_ALL=C awk -F: '
        /^[[:space:]]*Size:/ {
          val = $2
          gsub(/^[[:space:]]+|[[:space:]]+$/, "", val)
          if (val != "" && val !~ /No Module Installed|Unknown/) cnt++
        }
        END { if (cnt > 0) print cnt }
      ' <<<"$dmi_17" 2>/dev/null || true)"
      [[ "$used_cnt" =~ ^[0-9]+$ && "$used_cnt" -gt 0 ]] && mem_slots_used="$used_cnt"
    fi
  fi
}

collect_memory || true

# --- 4. Disks ---
disks_checked=0
disk_models=()
disk_media_types=()
disk_sizes_gb=()
disk_transports=()

collect_disks() {
  local lsblk_out="" line="" d_type="" d_model="" d_rota="" d_size="" d_tran="" media="" size_gb=""
  if ! command -v lsblk >/dev/null 2>&1; then
    return 0
  fi

  lsblk_out="$(LC_ALL=C lsblk -dn -b -P -o TYPE,MODEL,ROTA,SIZE,TRAN 2>/dev/null || true)"
  if [[ -z "$lsblk_out" ]]; then
    return 0
  fi
  disks_checked=1

  while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    d_type="$(trim "$(extract_lsblk_field "$line" "TYPE")")"
    [[ "$d_type" == "disk" ]] || continue

    d_model="$(trim "$(extract_lsblk_field "$line" "MODEL")")"
    [[ -n "$d_model" ]] || d_model="unchecked"

    d_rota="$(trim "$(extract_lsblk_field "$line" "ROTA")")"
    case "$d_rota" in
      0) media="SSD" ;;
      1) media="HDD" ;;
      *) media="unchecked" ;;
    esac

    d_size="$(trim "$(extract_lsblk_field "$line" "SIZE")")"
    if [[ "$d_size" =~ ^[0-9]+$ && "$d_size" -gt 0 ]]; then
      size_gb="$(LC_ALL=C awk -v b="$d_size" 'BEGIN { printf "%.2f", b / 1073741824 }')"
    else
      size_gb="unchecked"
    fi

    d_tran="$(trim "$(extract_lsblk_field "$line" "TRAN")")"
    [[ -n "$d_tran" ]] || d_tran="unchecked"

    disk_models+=("$d_model")
    disk_media_types+=("$media")
    disk_sizes_gb+=("$size_gb")
    disk_transports+=("$d_tran")
  done <<<"$lsblk_out"
}

collect_disks

# --- 5. GPUs ---
gpus_checked=0
gpu_names=()
gpu_vrams_gb=()

collect_gpus() {
  local nv_out="" lspci_out="" line="" nv_name="" nv_mib="" nv_gb="" g_name="" matched_vram=""
  local -a nv_names=()
  local -a nv_vrams=()
  local -a nv_used=()
  local idx=0 nv_low="" g_low=""

  if command -v nvidia-smi >/dev/null 2>&1; then
    nv_out="$(LC_ALL=C nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits 2>/dev/null)" || nv_out=""
    if [[ -n "$nv_out" ]]; then
      while IFS= read -r line; do
        line="$(trim "$line")"
        [[ -n "$line" ]] || continue
        nv_name="$(trim "${line%%,*}")"
        nv_mib="$(trim "${line#*,}")"
        if [[ "$nv_mib" =~ ^[0-9]+(\.[0-9]+)?$ ]]; then
          nv_gb="$(LC_ALL=C awk -v m="$nv_mib" 'BEGIN { if (m+0 > 0) printf "%.2f", m / 1024; else print "unchecked" }')"
        else
          nv_gb="unchecked"
        fi
        if [[ -n "$nv_name" ]]; then
          nv_names+=("$nv_name")
          nv_vrams+=("$nv_gb")
          nv_used+=(0)
        fi
      done <<<"$nv_out"
    fi
  fi

  if command -v lspci >/dev/null 2>&1; then
    lspci_out="$(LC_ALL=C lspci 2>/dev/null | grep -iE '^[0-9a-f:.]+ (vga compatible|3d|display) controller' || true)"
    gpus_checked=1
    if [[ -n "$lspci_out" ]]; then
      while IFS= read -r line; do
        line="$(trim "$line")"
        [[ -n "$line" ]] || continue
        # Strip leading PCI address and class label ("01:00.0 VGA compatible controller: ").
        g_name="$(sed -E 's/^[0-9a-fA-F:.]+[[:space:]]+[^:]+:[[:space:]]*//' <<<"$line")"
        g_name="$(trim "$g_name")"
        [[ -n "$g_name" ]] || continue

        matched_vram="unchecked"
        g_low="${g_name,,}"
        for (( idx = 0; idx < ${#nv_names[@]}; idx++ )); do
          (( nv_used[idx] == 0 )) || continue
          nv_low="${nv_names[idx],,}"
          if [[ "$g_low" == *"$nv_low"* || "$nv_low" == *"$g_low"* || ( "$g_low" == *nvidia* && "$nv_low" == *nvidia* ) ]]; then
            matched_vram="${nv_vrams[idx]}"
            nv_used[idx]=1
            break
          fi
        done

        gpu_names+=("$g_name")
        gpu_vrams_gb+=("$matched_vram")
      done <<<"$lspci_out"
    fi
  fi

  # Include any NVIDIA GPUs reported by nvidia-smi when lspci is unavailable or omitted them.
  if (( ${#nv_names[@]} > 0 )); then
    gpus_checked=1
    for (( idx = 0; idx < ${#nv_names[@]}; idx++ )); do
      if (( nv_used[idx] == 0 )); then
        gpu_names+=("${nv_names[idx]}")
        gpu_vrams_gb+=("${nv_vrams[idx]}")
      fi
    done
  fi
}

collect_gpus

# --- 6. Motherboard ---
mb_manufacturer="$(read_dmi_file "/sys/class/dmi/id/board_vendor")"
mb_product="$(read_dmi_file "/sys/class/dmi/id/board_name")"

# --- 7. UEFI / BIOS ---
uefi_vendor="$(read_dmi_file "/sys/class/dmi/id/bios_vendor")"
uefi_version="$(read_dmi_file "/sys/class/dmi/id/bios_version")"
uefi_release_date="$(read_dmi_file "/sys/class/dmi/id/bios_date")"

# --- Output ---
if (( JSON_OUT )); then
  printf '{"virtualization":{"is_virtual":%s,"environment":%s},' \
    "$(json_bool_or_str "$virt_is_virtual")" \
    "$(json_str "$virt_env")"

  printf '"cpu":{"name":%s,"cores":%s,"logical_processors":%s},' \
    "$(json_str "$cpu_name")" \
    "$(json_num_or_str "$cpu_cores")" \
    "$(json_num_or_str "$cpu_logical")"

  printf '"memory":{"total_gb":%s,"slots_used":%s,"slots_total":%s,"max_capacity_gb":%s},' \
    "$(json_num_or_str "$mem_total_gb")" \
    "$(json_num_or_str "$mem_slots_used")" \
    "$(json_num_or_str "$mem_slots_total")" \
    "$(json_num_or_str "$mem_max_cap_gb")"

  if (( ! disks_checked )); then
    printf '"disks":"unchecked",'
  else
    printf '"disks":['
    for (( i = 0; i < ${#disk_models[@]}; i++ )); do
      (( i > 0 )) && printf ','
      printf '{"model":%s,"media_type":%s,"size_gb":%s,"transport":%s}' \
        "$(json_str "${disk_models[i]}")" \
        "$(json_str "${disk_media_types[i]}")" \
        "$(json_num_or_str "${disk_sizes_gb[i]}")" \
        "$(json_str "${disk_transports[i]}")"
    done
    printf '],'
  fi

  if (( ! gpus_checked )); then
    printf '"gpus":"unchecked",'
  else
    printf '"gpus":['
    for (( i = 0; i < ${#gpu_names[@]}; i++ )); do
      (( i > 0 )) && printf ','
      printf '{"name":%s,"vram_gb":%s}' \
        "$(json_str "${gpu_names[i]}")" \
        "$(json_num_or_str "${gpu_vrams_gb[i]}")"
    done
    printf '],'
  fi

  printf '"motherboard":{"manufacturer":%s,"product":%s},' \
    "$(json_str "$mb_manufacturer")" \
    "$(json_str "$mb_product")"

  printf '"uefi":{"vendor":%s,"version":%s,"release_date":%s}}\n' \
    "$(json_str "$uefi_vendor")" \
    "$(json_str "$uefi_version")" \
    "$(json_str "$uefi_release_date")"
else
  printf '[Virtualization]\n'
  printf '  Is Virtual         : %s\n' "$virt_is_virtual"
  printf '  Environment        : %s\n' "$virt_env"
  printf '[CPU]\n'
  printf '  Name               : %s\n' "$cpu_name"
  printf '  Cores              : %s\n' "$cpu_cores"
  printf '  Logical Processors : %s\n' "$cpu_logical"
  printf '[Memory]\n'
  printf '  Total GB           : %s\n' "$mem_total_gb"
  printf '  Slots Used         : %s\n' "$mem_slots_used"
  printf '  Slots Total        : %s\n' "$mem_slots_total"
  printf '  Max Capacity GB    : %s\n' "$mem_max_cap_gb"
  printf '[Disks]\n'
  if (( ! disks_checked )); then
    printf '  unchecked\n'
  elif (( ${#disk_models[@]} == 0 )); then
    printf '  none\n'
  else
    for (( i = 0; i < ${#disk_models[@]}; i++ )); do
      printf '  - %s | %s | %s GB | %s\n' \
        "${disk_models[i]}" "${disk_media_types[i]}" "${disk_sizes_gb[i]}" "${disk_transports[i]}"
    done
  fi
  printf '[GPUs]\n'
  if (( ! gpus_checked )); then
    printf '  unchecked\n'
  elif (( ${#gpu_names[@]} == 0 )); then
    printf '  none\n'
  else
    for (( i = 0; i < ${#gpu_names[@]}; i++ )); do
      printf '  - %s | VRAM: %s GB\n' "${gpu_names[i]}" "${gpu_vrams_gb[i]}"
    done
  fi
  printf '[Motherboard]\n'
  printf '  Manufacturer       : %s\n' "$mb_manufacturer"
  printf '  Product            : %s\n' "$mb_product"
  printf '[UEFI]\n'
  printf '  Vendor             : %s\n' "$uefi_vendor"
  printf '  Version            : %s\n' "$uefi_version"
  printf '  Release Date       : %s\n' "$uefi_release_date"
fi

exit 0
