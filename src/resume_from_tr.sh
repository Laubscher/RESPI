#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"

if [ "$#" -lt 3 ]; then
  echo "Usage: resume_from_tr.sh <sample> <cpu> <FLUA|FLUB> [run_directory]" >&2
  echo "Example: resume_from_tr.sh V12_IA 10 FLUA" >&2
  exit 1
fi

sample="$1"
cpu="$2"
virus="$3"
run_dir="${4:-$PWD}"

run_dir="$(cd -- "$run_dir" && pwd)"
work_dir="${run_dir}/output/${sample}"
prefix="${work_dir}/${sample}"

trimmed_fastq="${prefix}_tr.fastq"
selected_reference="${prefix}.fa"

if [ ! -s "$trimmed_fastq" ]; then
  echo "Error: trimmed FASTQ not found: $trimmed_fastq" >&2
  exit 1
fi

if [ ! -s "$selected_reference" ]; then
  echo "Error: selected reference FASTA not found: $selected_reference" >&2
  exit 1
fi

case "$virus" in
  FLUA)
    segment_names=("PB2" "PB1" "PA" "HA" "NP" "NA" "M" "NS")
    ;;
  FLUB)
    segment_names=("PB1" "PB2" "PA" "HA" "NP" "NA" "M" "NS")
    ;;
  *)
    echo "Error: virus must be FLUA or FLUB" >&2
    exit 1
    ;;
esac

log_file="${prefix}_resume.log"
: > "$log_file"
exec > >(tee -a "$log_file") 2>&1

echo "Resume sample: $sample"
echo "Reuse trimmed FASTQ: $trimmed_fastq"
echo "Reuse selected reference: $selected_reference"

echo "Run final remapping, filtering and consensus..."
bash "$SCRIPT_DIR/map2FA.sh" "$prefix" "$cpu"

final_bam="${prefix}_RE.sorted.bam"
final_depth="${prefix}_RE.depth"
combined_coverage="${prefix}_coverage.tsv"

if [ ! -s "$final_bam" ]; then
  echo "Error: final BAM was not generated: $final_bam" >&2
  exit 1
fi

if [ ! -s "${prefix}_RE.fa" ]; then
  echo "Error: final FASTA was not generated: ${prefix}_RE.fa" >&2
  exit 1
fi

echo "Generate coverage plot from reads used for consensus..."

samtools depth -aa "$final_bam" > "$final_depth"

echo -e "Segment\tAccession\tGenome_positions\tDepth\tSegment_length" > "$combined_coverage"

mapfile -t references < <(
  samtools view -H "$final_bam" |
  awk -F '\t' '
    $1 == "@SQ" {
      name = ""
      len = ""
      for (i = 2; i <= NF; i++) {
        if ($i ~ /^SN:/) name = substr($i, 4)
        if ($i ~ /^LN:/) len = substr($i, 4)
      }
      if (name != "" && len != "") print name "\t" len
    }
  '
)

for i in "${!references[@]}"; do
  [ "$i" -ge 8 ] && break

  reference_name="$(printf '%s\n' "${references[$i]}" | cut -f1)"
  segment_length="$(printf '%s\n' "${references[$i]}" | cut -f2)"
  segment_name="${segment_names[$i]}"

  awk \
    -v segment="$segment_name" \
    -v accession="$reference_name" \
    -v seg_length="$segment_length" \
    'BEGIN {OFS="\t"} $1 == accession {print segment, accession, $2, $3, seg_length}' \
    "$final_depth" >> "$combined_coverage"
done

if [ "$(wc -l < "$combined_coverage")" -le 1 ]; then
  echo "Error: no coverage data found for plot" >&2
  exit 1
fi

Rscript \
  "$SCRIPT_DIR/coverage.r" \
  "$combined_coverage" \
  "${prefix}_coverage.pdf" \
  "$sample"

cp "${prefix}_coverage.pdf" "${run_dir}/${sample}_coverage.pdf"
cp "${prefix}_RE.fa" "${run_dir}/${sample}_RE.fa"

echo "Coverage plot written: ${run_dir}/${sample}_coverage.pdf"
echo "Final FASTA written: ${run_dir}/${sample}_RE.fa"
echo "Resume completed: $sample"
