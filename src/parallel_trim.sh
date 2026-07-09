#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"

usage() {
  echo "Usage: parallel_trim.sh <fastq_prefix> <cpu> [amplicon:true|false]"
  echo "Example: parallel_trim.sh sample01 10 true"
}

if [ "$#" -lt 2 ]; then
  usage >&2
  exit 1
fi

prefix="$1"
cpu="$2"
amplicon="${3:-true}"

input_fastq="${prefix}.fastq"
output_fastq="${prefix}_tr.fastq"

if [ ! -f "$input_fastq" ]; then
  echo "Error: input FASTQ not found: $input_fastq" >&2
  exit 1
fi

if ! [[ "$cpu" =~ ^[0-9]+$ ]] || [ "$cpu" -lt 1 ]; then
  echo "Error: cpu must be an integer >= 1" >&2
  exit 1
fi

if [ "$amplicon" != "true" ] && [ "$amplicon" != "false" ]; then
  echo "Error: amplicon must be true or false" >&2
  exit 1
fi

# With one CPU, run the normal trimming directly.
if [ "$cpu" -eq 1 ]; then
  bash "$SCRIPT_DIR/getReads.sh" "$prefix" 1 "$amplicon"
  exit 0
fi

# Use at most one process per requested CPU.
parts="$cpu"

# FASTQ files contain four lines per read.
total_lines="$(wc -l < "$input_fastq")"

if [ "$total_lines" -lt 4 ]; then
  echo "Error: FASTQ appears empty or incomplete: $input_fastq" >&2
  exit 1
fi

if [ $((total_lines % 4)) -ne 0 ]; then
  echo "Error: FASTQ line count is not divisible by 4: $input_fastq" >&2
  exit 1
fi

total_reads=$((total_lines / 4))

# Do not create more chunks than reads.
if [ "$parts" -gt "$total_reads" ]; then
  parts="$total_reads"
fi

reads_per_chunk=$(( (total_reads + parts - 1) / parts ))
lines_per_chunk=$((reads_per_chunk * 4))

# Unique temporary directory, safe when several samples run simultaneously.
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/respi_trim.XXXXXX")"

cleanup() {
  rm -rf "$tmp_dir"
}
trap cleanup EXIT

echo "Split ${total_reads} reads into up to ${parts} chunks"
echo "Temporary directory: $tmp_dir"

split \
  -d \
  -a 4 \
  -l "$lines_per_chunk" \
  --additional-suffix=.fastq \
  "$input_fastq" \
  "$tmp_dir/chunk_"

pids=()

for chunk in "$tmp_dir"/chunk_*.fastq; do
  chunk_prefix="${chunk%.fastq}"

  bash "$SCRIPT_DIR/getReads.sh" \
    "$chunk_prefix" \
    1 \
    "$amplicon" &

  pids+=("$!")
done

failed=0

for pid in "${pids[@]}"; do
  if ! wait "$pid"; then
    failed=1
  fi
done

if [ "$failed" -ne 0 ]; then
  echo "Error: at least one trimming process failed" >&2
  exit 1
fi

cat "$tmp_dir"/chunk_*_tr.fastq > "$output_fastq"

echo "Trimmed FASTQ written: $output_fastq"
