#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"

if [ "$#" -lt 3 ]; then
  echo "Usage: fastq2consensus.sh <fastq_prefix> <cpu> <FLUA|FLUB> [amplicon:true|false]" >&2
  exit 1
fi

input_prefix="$1"
cpu="$2"
virus="$3"
amplicon="${4:-true}"

input_dir="$(cd -- "$(dirname -- "$input_prefix")" && pwd)"
sample="$(basename -- "$input_prefix")"
input_fastq="${input_dir}/${sample}.fastq"

if [ ! -f "$input_fastq" ]; then
  echo "Error: input FASTQ not found: $input_fastq" >&2
  exit 1
fi

output_root="${input_dir}/output"
work_dir="${output_root}/${sample}"
work_prefix="${work_dir}/${sample}"

# A rerun of the same sample replaces its previous intermediate directory.
rm -rf "$work_dir"
mkdir -p "$work_dir"


log_file="${work_prefix}.log"
: > "$log_file"
exec > >(tee -a "$log_file") 2>&1

echo "Starting sample: $sample"
echo "Working directory: $work_dir"
echo "Virus: $virus"
echo "CPUs: $cpu"
echo "Amplicon trimming: $amplicon"

bash "$SCRIPT_DIR/parallel_trim.sh" \
  "$input_fastq" \
  "$work_prefix" \
  "$cpu" \
  "$amplicon"

echo "Map to reference..."
echo -e "Sample_ACCESSION\tGenome_positions\tDepth" > "${work_prefix}.depth"

case "$virus" in
  FLUA)
    bash "$SCRIPT_DIR/map2FLU.sh" "$work_prefix" "$cpu"
    echo "Generate consensus..."
    bash "$SCRIPT_DIR/sam2FLUAconsensus.sh" "$work_prefix"
    segment_prefix="A"
    ;;

  FLUB)
    bash "$SCRIPT_DIR/map2FLUB.sh" "$work_prefix" "$cpu"
    echo "Generate consensus..."
    bash "$SCRIPT_DIR/sam2FLUBconsensus.sh" "$work_prefix"
    segment_prefix="B"
    ;;

  *)
    echo "Unsupported virus in ONT flu branch: $virus" >&2
    exit 1
    ;;
esac

# Final remapping against the selected segment consensuses.
bash "$SCRIPT_DIR/map2FA.sh" "$work_prefix" "$cpu"

echo "Prepare combined 8-segment coverage plot..."

combined_coverage="${work_prefix}_coverage.tsv"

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

  fasta="${work_prefix}_${segment_prefix}${segment_number}.fst"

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

  awk \
    -v segment="$segment_name" \
    -v accession="$accession" \
    -v seg_length="$segment_length" \
    'BEGIN {OFS="\t"}
     $1 == accession {
       print segment, accession, $2, $3, seg_length
     }' \
    "${work_prefix}.depth" \
    >> "$combined_coverage"

done

if [ "$(wc -l < "$combined_coverage")" -gt 1 ]; then

  Rscript \
    "$SCRIPT_DIR/coverage.r" \
    "$combined_coverage" \
    "${work_prefix}_coverage.pdf" \
    "$sample"

  cp "${work_prefix}_coverage.pdf" "${input_dir}/${sample}_coverage.pdf"
  echo "Coverage plot written: ${input_dir}/${sample}_coverage.pdf"

else

  echo "Warning: no coverage data found for combined plot" >&2

fi

if [ ! -s "${work_prefix}_RE.fa" ]; then
  echo "Error: final FASTA was not generated: ${work_prefix}_RE.fa" >&2
  exit 1
fi

cp "${work_prefix}_RE.fa" "${input_dir}/${sample}_RE.fa"
echo "Final FASTA written: ${input_dir}/${sample}_RE.fa"

echo "All intermediate files kept in: $work_dir"
