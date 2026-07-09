#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"

if [ "$#" -lt 1 ]; then
  echo "Usage: getReads.sh <fastq_prefix> [unused_cpu] [amplicon:true|false]" >&2
  exit 1
fi

prefix="$1"
amplicon="${3:-true}"

echo "Remove ONT adapters: ${prefix}.fastq"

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

elif [ "$amplicon" = "false" ]; then
  echo "Metagenomic mode: no influenza-primer trimming"
  mv "${prefix}_tr1.fastq" "${prefix}_tr.fastq"

else
  echo "Error: amplicon must be true or false, received: $amplicon" >&2
  exit 1
fi
