#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
bam="$1"; table="$2"; pdf="$3"; sample="$4"
depth_file="${table%.tsv}.depth.tsv"
samtools depth -aa "$bam" > "$depth_file"
echo -e "Segment\tAccession\tGenome_positions\tDepth\tSegment_length" > "$table"
while IFS=$'\t' read -r ref len; do
  label="${ref##*_}"
  awk -v ref="$ref" -v label="$label" -v len="$len" 'BEGIN{OFS="\t"} $1==ref {print label,ref,$2,$3,len}' "$depth_file" >> "$table"
done < <(samtools view -H "$bam" | awk -F '\t' '$1=="@SQ" {n="";l=""; for(i=2;i<=NF;i++){if($i~/^SN:/)n=substr($i,4); if($i~/^LN:/)l=substr($i,4)} if(n!=""&&l!="")print n"\t"l}')
Rscript "$SCRIPT_DIR/coverage.r" "$table" "$pdf" "$sample"
