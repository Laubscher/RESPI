#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
prefix="$1"; cpu="$2"; r1="$3"; r2="$4"
db="$SCRIPT_DIR/../db/databaseFLU2026_V1"
rm -f "${prefix}.fa"
for segment in {1..8}; do
  bash "$SCRIPT_DIR/map_initial.sh" "$prefix" "$cpu" "$r1" "$r2" "$db/B_segment${segment}.fst" "B${segment}"
  mode=append; [ "$segment" -eq 1 ] && mode=overwrite
  bash "$SCRIPT_DIR/refine_mapping.sh" "${prefix}_B${segment}" "${prefix##*/}_B${segment}" "$mode"
done
