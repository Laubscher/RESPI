#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"

if [ "$#" -lt 3 ]; then
  echo "Usage: fastq2consensus.sh <fastq_prefix> <cpu> <FLUA|FLUB> [amplicon:true|false]" >&2
  exit 1
fi

prefix="$1"
cpu="$2"
virus="$3"
amplicon="${4:-true}"

echo "Starting..."
echo "logfile; Sample:${prefix}" > "${prefix}.log"

bash "$SCRIPT_DIR/parallel_trim.sh" \
  "$prefix" \
  "$cpu" \
  "$amplicon"

echo "Map to reference..."
echo "$virus"

echo -e "Sample_ACCESSION\tGenome_positions\tDepth" > "${prefix}.depth"

case "$virus" in
  FLUA)
    bash "$SCRIPT_DIR/map2FLU.sh" "$prefix" "$cpu"
    echo "Generate consensus..."
    bash "$SCRIPT_DIR/sam2FLUAconsensus.sh" "$prefix"
    segment_prefix="A"
    ;;

  FLUB)
    bash "$SCRIPT_DIR/map2FLUB.sh" "$prefix" "$cpu"
    echo "Generate consensus..."
    bash "$SCRIPT_DIR/sam2FLUBconsensus.sh" "$prefix"
    segment_prefix="B"
    ;;

  *)
    echo "Unsupported virus in ONT flu branch: $virus" >&2
    exit 1
    ;;
esac

bash "$SCRIPT_DIR/map2FA.sh" "$prefix" "$cpu"

echo "Prepare combined 8-segment coverage plot..."

combined_coverage="${prefix}_coverage.tsv"

echo -e "Segment\tAccession\tGenome_positions\tDepth\tSegment_length" \
  > "$combined_coverage"

segment_names=(
  "PB2"
  "PB1"
  "PA"
  "HA"
  "NP"
  "NA"
  "M"
  "NS"
)

for segment_number in {1..8}; do

  fasta="${prefix}_${segment_prefix}${segment_number}.fst"

  if [ ! -s "$fasta" ]; then
    echo "Warning: missing consensus file for segment ${segment_number}: $fasta" >&2
    continue
  fi

  segment_name="${segment_names[$((segment_number - 1))]}"

  accession="$(
    grep -m1 '^>' "$fasta" \
      | sed 's/^>//' \
      | awk '{print $1}'
  )"

  segment_length="$(
    grep -v '^>' "$fasta" \
      | tr -d '[:space:]' \
      | wc -c
  )"

  if [ -z "$accession" ] || [ "$segment_length" -le 0 ]; then
    echo "Warning: invalid consensus for segment ${segment_number}: $fasta" >&2
    continue
  fi

  # Keep only the selected reference accession for this segment.
  # Add the segment name and its real sequence length.
  awk \
    -v segment="$segment_name" \
    -v accession="$accession" \
    -v seg_length="$segment_length" \
    'BEGIN {OFS="\t"}
     $1 == accession {
       print segment, accession, $2, $3, seg_length
     }' \
    "${prefix}.depth" \
    >> "$combined_coverage"

done

if [ "$(wc -l < "$combined_coverage")" -gt 1 ]; then

  Rscript \
    "$SCRIPT_DIR/coverage.r" \
    "$combined_coverage" \
    "${prefix}_coverage.pdf"

  echo "Coverage plot written: ${prefix}_coverage.pdf"

else

  echo "Warning: no coverage data found for combined plot" >&2

fi

# Keep the final remapping coverage output if it is used elsewhere,
# but do not generate one PDF per segment anymore.
if [ -s "${prefix}_RE.fasta" ] && [ -s "${prefix}_RE.depth" ]; then

  for ac in $(grep '^>' "${prefix}_RE.fasta" | cut -f2 -d ">"); do

    echo -e "Sample_ACCESSION\tGenome_positions\tDepth" > "${ac}.depth"
    grep "$ac" "${prefix}_RE.depth" >> "${ac}.depth" || true

  done

fi

rm -f "${prefix}"*.fst
rm -f "${prefix}"*.sam
