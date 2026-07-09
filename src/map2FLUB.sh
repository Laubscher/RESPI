#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"
prefix="$1"
cpu="${2:-10}"
reads="${prefix}_tr.fastq"
db="$SCRIPT_DIR/../db/dataBaseFLU2026_V1"

for segment in {1..8}; do
  minimap2 -t "$cpu" -ax map-ont \
    "$db/B_segment${segment}.fst" \
    "$reads" \
    > "${prefix}_B${segment}.sam"
done
