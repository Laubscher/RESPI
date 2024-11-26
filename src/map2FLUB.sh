#!/bin/bash

SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]:-$0}"; )" &> /dev/null && pwd 2> /dev/null; )";

minimap2 -ax sr $SCRIPT_DIR/../db/dataBaseFLU2023_V1/B_segment1.fst $1_R1_001.fastq $1_R2_001.fastq > $1_B1.sam

minimap2 -ax sr $SCRIPT_DIR/../db/dataBaseFLU2023_V1/B_segment2.fst $1_R1_001.fastq $1_R2_001.fastq > $1_B2.sam

minimap2 -ax sr $SCRIPT_DIR/../db/dataBaseFLU2023_V1/B_segment3.fst $1_R1_001.fastq $1_R2_001.fastq > $1_B3.sam

minimap2 -ax sr $SCRIPT_DIR/../db/dataBaseFLU2023_V1/B_segment4.fst $1_R1_001.fastq $1_R2_001.fastq > $1_B4.sam

minimap2 -ax sr $SCRIPT_DIR/../db/dataBaseFLU2023_V1/B_segment5.fst $1_R1_001.fastq $1_R2_001.fastq > $1_B5.sam

minimap2 -ax sr $SCRIPT_DIR/../db/dataBaseFLU2023_V1/B_segment6.fst $1_R1_001.fastq $1_R2_001.fastq > $1_B6.sam

minimap2 -ax sr $SCRIPT_DIR/../db/dataBaseFLU2023_V1/B_segment7.fst $1_R1_001.fastq $1_R2_001.fastq > $1_B7.sam

minimap2 -ax sr $SCRIPT_DIR/../db/dataBaseFLU2023_V1/B_segment8.fst $1_R1_001.fastq $1_R2_001.fastq > $1_B8.sam


