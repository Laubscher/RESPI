#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -ne 3 ]; then
  echo "Usage: refine_mapping.sh <bam_prefix_without.sorted.bam> <output_header> <append|overwrite>" >&2
  exit 1
fi

bam_prefix="$1"
output_header="$2"
mode="$3"
bam="${bam_prefix}.sorted.bam"
all_consensus="${bam_prefix}.fasta"
best_consensus="${bam_prefix}.best.fasta"
initial_depth="${RESPI_INITIAL_DEPTH:-1}"

[ -s "$bam" ] || { echo "Error: BAM not found: $bam" >&2; exit 1; }
bash "$SCRIPT_DIR/bam2consensusIVA-illumina.sh" "$bam" "$all_consensus" "$initial_depth" original
python3 "$SCRIPT_DIR/select_best_consensus.py" "$all_consensus" "$best_consensus" "$output_header"

case "$mode" in
  overwrite) cat "$best_consensus" > "${bam_prefix%_*}.fa" ;;
  append) cat "$best_consensus" >> "${bam_prefix%_*}.fa" ;;
  *) echo "Error: mode must be append or overwrite" >&2; exit 1 ;;
esac
