#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -ne 4 ]; then
  echo "Usage: map2RSV.sh <output_prefix> <cpu> <R1> <R2>" >&2
  exit 1
fi

prefix="$1"
cpu="$2"
r1="$3"
r2="$4"
db="$SCRIPT_DIR/../db/databaseRSV2026_V1"
reference="$db/RSV.fst"

rm -f "${prefix}.fa"

bash "$SCRIPT_DIR/map_initial.sh" \
  "$prefix" \
  "$cpu" \
  "$r1" \
  "$r2" \
  "$reference" \
  "RSV"

bash "$SCRIPT_DIR/refine_mapping.sh" \
  "${prefix}_RSV" \
  "${prefix##*/}_RSV" \
  overwrite
