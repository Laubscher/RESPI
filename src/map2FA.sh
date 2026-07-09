#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"
prefix="$1"
cpu="${2:-10}"
threshold=10

minimap2 -t "$cpu" -ax map-ont \
  "${prefix}.fa" \
  "${prefix}_tr.fastq" \
  > "${prefix}_RE.sam"

grep ">" "${prefix}.fa" | cut -f2 -d ">" > "${prefix}_RE.AC"

samtools sort "${prefix}_RE.sam" -o "${prefix}_RE.sorted1.bam"
samtools index "${prefix}_RE.sorted1.bam"
samtools view -bq 40 "${prefix}_RE.sorted1.bam" > "${prefix}_RE.filtered2.bam"
samtools view -e 'length(seq)>500' -O BAM \
  -o "${prefix}_RE.filtered.bam" \
  "${prefix}_RE.filtered2.bam"
samtools sort "${prefix}_RE.filtered.bam" -o "${prefix}_RE.sorted.bam"
samtools index "${prefix}_RE.sorted.bam"
samtools depth "${prefix}_RE.sorted.bam" > "${prefix}_RE.depth"

bash "$SCRIPT_DIR/bam2consensusIVA.sh" \
  "${prefix}_RE" \
  "${prefix}_RE.AC" \
  "$cpu" \
  "$threshold"

python3 "$SCRIPT_DIR/cropN2.py" "${prefix}_RE.fasta" > "${prefix}_RE.fa"
