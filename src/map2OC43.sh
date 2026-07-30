#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
prefix="$1"; cpu="$2"; r1="$3"; r2="$4"
db="$SCRIPT_DIR/../db/databaseCOV2026_V1"
rm -f "${prefix}.fa"
bash "$SCRIPT_DIR/map_initial.sh" "$prefix" "$cpu" "$r1" "$r2" "$db/OC43.fst" "OC43"
bash "$SCRIPT_DIR/refine_mapping.sh" "${prefix}_OC43" "${prefix##*/}_OC43" overwrite
