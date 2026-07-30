#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 4 ]; then
  echo "Usage: bam2consensusIVA-illumina.sh <input.bam> <output.fa> <min_depth> <header_mode:original|filename>" >&2
  exit 1
fi

bam="$1"
output="$2"
min_depth="$3"
header_mode="$4"
af_threshold="${RESPI_ILLUMINA_AF:-0.5}"
indel_threshold="${RESPI_ILLUMINA_INDEL_AF:-0.5}"
base_quality="${RESPI_ILLUMINA_BASEQ:-20}"
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/respi_ivar.XXXXXX")"
trap 'rm -rf "$tmp_dir"' EXIT

: > "$output"
mapfile -t contigs < <(samtools view -H "$bam" | awk -F '\t' '$1=="@SQ" {for(i=2;i<=NF;i++) if($i~/^SN:/) print substr($i,4)}')

for contig in "${contigs[@]}"; do
  safe_contig="$(printf '%s' "$contig" | tr '/[:space:]' '__')"
  contig_bam="$tmp_dir/${safe_contig}.bam"
  ivar_prefix="$tmp_dir/${safe_contig}"
  samtools view -b -o "$contig_bam" "$bam" "$contig"
  samtools mpileup -aa -A -B -d 0 -Q 0 "$contig_bam" | ivar consensus -p "$ivar_prefix" -q "$base_quality" -t "$af_threshold" -c "$indel_threshold" -m "$min_depth" -n N
  if [ "$header_mode" = "original" ]; then
    header="$contig"
  elif [ "$header_mode" = "filename" ]; then
    header="$(basename "$output" .fa)"
  else
    echo "Error: header_mode must be original or filename" >&2
    exit 1
  fi
  awk -v header="$header" '/^>/ {print ">" header; next} {print}' "${ivar_prefix}.fa" >> "$output"
done
