#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 6 ]; then
  echo "Usage: map_initial.sh <output_prefix> <cpu> <R1> <R2> <reference.fst> <label>" >&2
  exit 1
fi

prefix="$1"
cpu="$2"
r1="$3"
r2="$4"
reference="$5"
label="$6"

[ -s "$reference" ] || { echo "Error: reference not found or empty: $reference" >&2; exit 1; }
grep -q '^>' "$reference" || { echo "Error: no FASTA sequence in $reference" >&2; exit 1; }

sam="${prefix}_${label}.sam"
bam="${prefix}_${label}.sorted.bam"

minimap2 -t "$cpu" -ax sr "$reference" "$r1" "$r2" > "$sam"
samtools sort -@ "$cpu" -o "$bam" "$sam"
samtools index "$bam"
rm -f "$sam"
