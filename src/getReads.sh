#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"

prefix="$1"
amplicon="${3:-true}"

echo "Remove ONT adapters"
python3 "$SCRIPT_DIR/../porexop/porechop-runner.py" \
  -i "${prefix}.fastq" \
  -o "${prefix}_tr1.fastq"

if [ "$amplicon" = "true" ]; then
  echo "Remove influenza A/B amplification primers"
  python3 "$SCRIPT_DIR/../porexop/porechop-runner-flu.py" \
    --force_all_adapters \
    --end_size 50 \
    --no_split \
    -i "${prefix}_tr1.fastq" \
    -o "${prefix}_tr.fastq"
  rm -f "${prefix}_tr1.fastq"
else
  echo "Metagenomic mode: no influenza-primer trimming"
  mv "${prefix}_tr1.fastq" "${prefix}_tr.fastq"
fi
