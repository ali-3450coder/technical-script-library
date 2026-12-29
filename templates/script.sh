#!/usr/bin/env bash
# One-line description of the script.
# Copy this file into scripts/<topic>/<name>.sh and replace this note with real
# repo-relative links using "Ders : ...", "Rehber : ...", and "Kart : ...".
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: script.sh [--dry-run]

  --dry-run   Print a notice and exit without changing the system
  -h, --help  Show this help text

Exit codes:
  0  Success
  1  Runtime error
  2  Invalid usage
USAGE
}

DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run) DRY_RUN=1 ;;
    -h|--help) usage; exit 0 ;;
    *)
      echo "Error: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

if (( DRY_RUN )); then
  echo "Dry-Run: No system changes performed."
  exit 0
fi

echo "Template OK."
