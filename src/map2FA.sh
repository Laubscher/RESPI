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
samtools view -h -e 'qlen-sclen>=500' "${prefix}_RE.filtered2.bam" | awk -v max_del=1000 '
BEGIN {
  OFS="\t"
}

$1 ~ /^@/ {
  print
  next
}

{
  cigar=$6
  bad=0

  while (match(cigar, /[0-9]+[MIDNSHP=X]/)) {
    token=substr(cigar, RSTART, RLENGTH)
    size=substr(token, 1, length(token)-1)+0
    op=substr(token, length(token), 1)

    if (op=="D" && size>max_del) {
      bad=1
      break
    }

    cigar=substr(cigar, RSTART+RLENGTH)
  }

  if (!bad) {
    print
  }
}' \
| samtools view -O BAM -o "${prefix}_RE.filtered.bam" -
samtools sort "${prefix}_RE.filtered.bam" -o "${prefix}_RE.sorted.bam"
samtools index "${prefix}_RE.sorted.bam"
samtools depth -aa "${prefix}_RE.sorted.bam" > "${prefix}_RE.depth"

bash "$SCRIPT_DIR/bam2consensusIVA.sh" \
  "${prefix}_RE" \
  "${prefix}_RE.AC" \
  "$cpu" \
  "$threshold"

python3 "$SCRIPT_DIR/cropN2.py" "${prefix}_RE.fasta" > "${prefix}_RE.fa"
