#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -ne 5 ]; then
  echo "Usage: map2FA-illumina.sh <prefix> <cpu> <R1> <R2> <min_depth>" >&2
  exit 1
fi

prefix="$1"
cpu="$2"
r1="$3"
r2="$4"
min_depth="$5"
mapq="${RESPI_ILLUMINA_MAPQ:-20}"

minimap2 -t "$cpu" -ax sr --secondary=no "${prefix}.fa" "$r1" "$r2" | samtools sort -@ "$cpu" -o "${prefix}_RE.sorted1.bam" -
samtools index "${prefix}_RE.sorted1.bam"
samtools view -@ "$cpu" -b -F 2820 -q "$mapq" -o "${prefix}_RE.sorted.bam" "${prefix}_RE.sorted1.bam"
samtools index "${prefix}_RE.sorted.bam"
bash "$SCRIPT_DIR/bam2consensusIVA-illumina.sh" "${prefix}_RE.sorted.bam" "${prefix}_RE.fa" "$min_depth" original
bash "$SCRIPT_DIR/make_coverage.sh" "${prefix}_RE.sorted.bam" "${prefix}_coverage.tsv" "${prefix}_coverage.pdf" "${prefix##*/}"
