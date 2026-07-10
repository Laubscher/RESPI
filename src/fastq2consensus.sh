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

    # Influenza A segment numbering:
    # 1 PB2, 2 PB1, 3 PA, 4 HA, 5 NP, 6 NA, 7 M, 8 NS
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
    ;;

  FLUB)
    bash "$SCRIPT_DIR/map2FLUB.sh" "$work_prefix" "$cpu"

    echo "Generate consensus..."
    bash "$SCRIPT_DIR/sam2FLUBconsensus.sh" "$work_prefix"

    # Influenza B segment numbering:
    # 1 PB1, 2 PB2, 3 PA, 4 HA, 5 NP, 6 NA, 7 M, 8 NS
    segment_names=(
      "PB1"
      "PB2"
      "PA"
      "HA"
      "NP"
      "NA"
      "M"
      "NS"
    )
    ;;

  *)
    echo "Unsupported virus in ONT flu branch: $virus" >&2
    exit 1
    ;;
esac

# Final remapping against the selected segment consensuses.
# map2FA.sh applies MAPQ >= 40 and alen >= 500 before generating
# the final BAM used for the consensus.
bash "$SCRIPT_DIR/map2FA.sh" "$work_prefix" "$cpu"

echo "Prepare combined 8-segment coverage plot from consensus reads..."

final_bam="${work_prefix}_RE.sorted.bam"
final_depth="${work_prefix}_RE.depth"
combined_coverage="${work_prefix}_coverage.tsv"

if [ ! -s "$final_bam" ]; then
  echo "Error: final filtered BAM not found: $final_bam" >&2
  exit 1
fi

# Include zero-coverage positions in the plot.
samtools depth -aa "$final_bam" > "$final_depth"

echo -e "Segment\tAccession\tGenome_positions\tDepth\tSegment_length" \
  > "$combined_coverage"

mapfile -t references < <(
  samtools view -H "$final_bam" \
    | awk -F '\t' '
        $1 == "@SQ" {
          name = ""
          len = ""

          for (i = 2; i <= NF; i++) {
            if ($i ~ /^SN:/) {
              name = substr($i, 4)
            }

            if ($i ~ /^LN:/) {
              len = substr($i, 4)
            }
          }

          if (name != "" && len != "") {
            print name "\t" len
          }
        }
      '
)

fallback_segment_number=1

for reference_data in "${references[@]}"; do

  reference_name="$(printf '%s\n' "$reference_data" | cut -f1)"
  segment_length="$(printf '%s\n' "$reference_data" | cut -f2)"

  # Expected final reference names end in _A1 ... _A8 or _B1 ... _B8.
  # If not, use BAM-header order as a fallback.
  if [[ "$reference_name" =~ _[AB]([1-8])$ ]]; then
    segment_number="${BASH_REMATCH[1]}"
  else
    segment_number="$fallback_segment_number"
  fi

  fallback_segment_number=$((fallback_segment_number + 1))

  if [ "$segment_number" -lt 1 ] || [ "$segment_number" -gt 8 ]; then
    echo "Warning: unable to assign segment label to reference: $reference_name" >&2
    continue
  fi

  segment_name="${segment_names[$((segment_number - 1))]}"

  awk \
    -v segment="$segment_name" \
    -v accession="$reference_name" \
    -v seg_length="$segment_length" \
    'BEGIN {OFS="\t"}
     $1 == accession {
       print segment, accession, $2, $3, seg_length
     }' \
    "$final_depth" \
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