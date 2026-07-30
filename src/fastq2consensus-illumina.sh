#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -lt 4 ]; then
  echo "Usage: fastq2consensus-illumina.sh <sample_prefix> <cpu> <virus> <min_depth> [trim:true|false]" >&2
  exit 1
fi

input_prefix="$1"
cpu="$2"
virus="$3"
min_depth="$4"
trim="${5:-false}"

find_read() {
  local prefix="$1"
  local read_number="$2"
  local candidate

  # Prefer the standard Illumina bcl2fastq naming convention.
  candidates=("${prefix}_R${read_number}_001.fastq.gz" "${prefix}_R${read_number}_001.fq.gz" "${prefix}_R${read_number}_001.fastq" "${prefix}_R${read_number}_001.fq" "${prefix}_R${read_number}.fastq.gz" "${prefix}_R${read_number}.fq.gz" "${prefix}_R${read_number}.fastq" "${prefix}_R${read_number}.fq")
  for candidate in "${candidates[@]}"; do
    if [ -s "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  return 1
}

r1="$(find_read "$input_prefix" 1)" || {
  echo "Error: R1 not found for ${input_prefix}" >&2
  echo "Expected for example: ${input_prefix}_R1_001.fastq.gz" >&2
  exit 1
}

r2="$(find_read "$input_prefix" 2)" || {
  echo "Error: R2 not found for ${input_prefix}" >&2
  echo "Expected for example: ${input_prefix}_R2_001.fastq.gz" >&2
  exit 1
}

input_dir="$(cd -- "$(dirname -- "$input_prefix")" && pwd)"
sample="$(basename -- "$input_prefix")"
output_root="${input_dir}/output"
work_dir="${output_root}/${sample}"
work_prefix="${work_dir}/${sample}"

rm -rf "$work_dir"
mkdir -p "$work_dir"

log_file="${work_prefix}.log"
: > "$log_file"
exec > >(tee -a "$log_file") 2>&1

echo "Sample: $sample"
echo "Virus: $virus"
echo "R1: $r1"
echo "R2: $r2"
echo "CPUs: $cpu"
echo "Minimum final depth: $min_depth"

if [ "$trim" = "true" ]; then
  echo "Error: Illumina trimming is reserved but not implemented yet" >&2
  exit 1
elif [ "$trim" != "false" ]; then
  echo "Error: trim must be true or false" >&2
  exit 1
fi

# The current Illumina workflow starts from already processed paired-end FASTQ files.
reads_r1="$r1"
reads_r2="$r2"

case "$virus" in
  FLUA) bash "$SCRIPT_DIR/map2FLUA.sh" "$work_prefix" "$cpu" "$reads_r1" "$reads_r2" ;;
  FLUB) bash "$SCRIPT_DIR/map2FLUB.sh" "$work_prefix" "$cpu" "$reads_r1" "$reads_r2" ;;
  229E) bash "$SCRIPT_DIR/map2229E.sh" "$work_prefix" "$cpu" "$reads_r1" "$reads_r2" ;;
  NL63) bash "$SCRIPT_DIR/map2NL63.sh" "$work_prefix" "$cpu" "$reads_r1" "$reads_r2" ;;
  OC43) bash "$SCRIPT_DIR/map2OC43.sh" "$work_prefix" "$cpu" "$reads_r1" "$reads_r2" ;;
  HKU1) bash "$SCRIPT_DIR/map2HKU1.sh" "$work_prefix" "$cpu" "$reads_r1" "$reads_r2" ;;
  RSV) bash "$SCRIPT_DIR/map2RSV.sh" "$work_prefix" "$cpu" "$reads_r1" "$reads_r2" ;;
  *) echo "Error: unsupported virus: $virus" >&2; exit 1 ;;
esac

[ -s "${work_prefix}.fa" ] || { echo "Error: refined reference was not generated" >&2; exit 1; }

bash "$SCRIPT_DIR/map2FA-illumina.sh" "$work_prefix" "$cpu" "$reads_r1" "$reads_r2" "$min_depth"

cp "${work_prefix}_RE.fa" "${input_dir}/${sample}_RE.fa"
cp "${work_prefix}_coverage.pdf" "${input_dir}/${sample}_coverage.pdf"

echo "Final FASTA: ${input_dir}/${sample}_RE.fa"
echo "Coverage plot: ${input_dir}/${sample}_coverage.pdf"
echo "Intermediate files: $work_dir"
