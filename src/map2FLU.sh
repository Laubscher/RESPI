#!/bin/bash

SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]:-$0}"; )" &> /dev/null && pwd 2> /dev/null; )";



CPU=10


minimap2 -t $CPU -ax map-ont $SCRIPT_DIR/../db/dataBaseFLU2025_V1/A_segment1.fst $1.fastq> $1_A1.sam

minimap2 -t $CPU -ax map-ont $SCRIPT_DIR/../db/dataBaseFLU2025_V1/A_segment2.fst $1.fastq> $1_A2.sam

minimap2 -t $CPU -ax map-ont $SCRIPT_DIR/../db/dataBaseFLU2025_V1/A_segment3.fst $1.fastq> $1_A3.sam

minimap2 -t $CPU -ax map-ont $SCRIPT_DIR/../db/dataBaseFLU2025_V1/A_segment4.fst $1.fastq> $1_A4.sam

minimap2 -t $CPU -ax map-ont $SCRIPT_DIR/../db/dataBaseFLU2025_V1/A_segment5.fst $1.fastq> $1_A5.sam

minimap2 -t $CPU -ax map-ont $SCRIPT_DIR/../db/dataBaseFLU2025_V1/A_segment6.fst $1.fastq> $1_A6.sam

minimap2 -t $CPU -ax map-ont $SCRIPT_DIR/../db/dataBaseFLU2025_V1/A_segment7.fst $1.fastq> $1_A7.sam

minimap2 -t $CPU -ax map-ont $SCRIPT_DIR/../db/dataBaseFLU2025_V1/A_segment8.fst $1.fastq> $1_A8.sam


