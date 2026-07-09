#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"

prefix="$1"
cpu="$2"
virus="$3"
amplicon="${4:-true}"

echo "Starting..."
echo "logfile; Sample:${prefix}" > "${prefix}.log"

bash "$SCRIPT_DIR/getReads.sh" "$prefix" "$cpu" "$amplicon"

echo "Map to reference..."
echo "$virus"
echo -e "Sample_ACCESSION\tGenome_positions\tDepth" > "${prefix}.depth"

case "$virus" in
  FLUA)
    bash "$SCRIPT_DIR/map2FLU.sh" "$prefix" "$cpu"
    echo "Generate consensus..."
    bash "$SCRIPT_DIR/sam2FLUAconsensus.sh" "$prefix"
    ;;
  FLUB)
    bash "$SCRIPT_DIR/map2FLUB.sh" "$prefix" "$cpu"
    echo "Generate consensus..."
    bash "$SCRIPT_DIR/sam2FLUBconsensus.sh" "$prefix"
    ;;
  *)
    echo "Unsupported virus in ONT flu branch: $virus" >&2
    exit 1
    ;;
esac

bash "$SCRIPT_DIR/map2FA.sh" "$prefix" "$cpu"

echo "Generate coverage plots..."
for fasta in "${prefix}"*.fst; do
  [ -e "$fasta" ] || continue
  seg_prefix="${fasta%%.*}"
  ac="$(grep ">" "$fasta" | cut -f2 -d ">")"
  echo -n "$seg_prefix $ac "
  echo -n "$(( $(grep -c "$ac" "${seg_prefix}.sam" || true) - 2 ))"

  echo -e "Sample_ACCESSION\tGenome_positions\tDepth" > "${ac}.depth"
  grep "$ac" "${prefix}.depth" >> "${ac}.depth" || true
  Rscript "$SCRIPT_DIR/coverage.r" "${ac}.depth"
  mv Rplots.pdf "${ac}.pdf"
  echo " $(python3 "$SCRIPT_DIR/depth.py" "${ac}.depth")"
done

rm -f "${prefix}"*.fst

for ac in $(grep ">" "${prefix}_RE.fasta" | cut -f2 -d ">"); do
  echo -n "$prefix $ac "
  echo -n "$(( $(grep -c "$ac" "${prefix}_RE.sam" || true) - 2 ))"

  echo -e "Sample_ACCESSION\tGenome_positions\tDepth" > "${ac}.depth"
  grep "$ac" "${prefix}_RE.depth" >> "${ac}.depth" || true
  Rscript "$SCRIPT_DIR/coverage.r" "${ac}.depth"
  mv Rplots.pdf "${ac}_RE.pdf"
  echo " $(python3 "$SCRIPT_DIR/depth.py" "${ac}.depth")"
done

rm -f "${prefix}"*.sam
