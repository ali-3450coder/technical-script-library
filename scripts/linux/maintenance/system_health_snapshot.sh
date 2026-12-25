#!/usr/bin/env bash
# Ders   : dersler/3-sistem/17-sistem-sagligi.md
# Rehber : rehber/sistem-bilgisi.md
# Kart   : scripts/linux/maintenance/system_health_snapshot.md
set -euo pipefail
IFS=$'\n\t'

DRY_RUN=0
JSON_OUT=0

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --json) JSON_OUT=1 ;;
    *) echo "Unknown argument: $arg" >&2; exit 2 ;;
  esac
done

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "Dry-Run: No system changes performed."
  exit 0
fi

ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
os_name="$(uname -srmo)"
root_free="$(df -h / | awk 'NR==2 {print $4}')"

if [[ "$JSON_OUT" -eq 1 ]]; then
  printf '{"timestamp":"%s","os":"%s","root_free":"%s"}\n' "$ts" "$os_name" "$root_free"
else
  printf 'Timestamp : %s\nOS        : %s\nRoot Free : %s\n' "$ts" "$os_name" "$root_free"
fi
