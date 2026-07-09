#!/bin/bash

SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]:-$0}"; )" &> /dev/null && pwd 2> /dev/null; )";

minimap2 -ax sr $SCRIPT_DIR/../db/Coronavirus/NL63.fst $1_R1_001.fastq $1_R2_001.fastq > $1.sam
