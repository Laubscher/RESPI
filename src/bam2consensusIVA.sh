#!/bin/bash

set -euo pipefail

# Arguments:
# $1 = prefix, for example /path/output/test/test_RE
# $2 = accession list
# $3 = CPU count, currently unused
# $4 = minimum consensus depth

prefix="$1"
accession_file="$2"
cpu="${3:-1}"
min_depth="${4:-10}"

bam_file="${prefix}.sorted.bam"
af_threshold="0.6"
output_fasta="${prefix}.fasta"

: > "$output_fasta"

while IFS= read -r segment; do

  [ -n "$segment" ] || continue

  segment_bam="${prefix}.${segment}.bam"
  ivar_prefix="${prefix}_${segment}"
  ivar_fasta="${ivar_prefix}.fa"

  samtools view \
    -b \
    -o "$segment_bam" \
    "$bam_file" \
    "$segment"

  samtools mpileup \
    -A \
    -Q 0 \
    "$segment_bam" \
  | ivar consensus \
      -p "$ivar_prefix" \
      -q 10 \
      -t "$af_threshold" \
      -m "$min_depth"

  # iVar creates a long header containing the complete output path.
  # Replace it directly with the original segment name.
  awk \
    -v header="$segment" \
    'BEGIN {OFS=""}
     /^>/ {
       print ">", header
       next
     }
     {
       print
     }' \
    "$ivar_fasta" \
    >> "$output_fasta"

  rm -f \
    "$segment_bam" \
    "$ivar_fasta"

done < "$accession_file"
