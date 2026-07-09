#!/bin/bash

  echo "FLU" >> $1.log
  samtools sort $1_B1.sam -o $1_B1.sorted.bam
  samtools sort $1_B2.sam -o $1_B2.sorted.bam
  samtools sort $1_B3.sam -o $1_B3.sorted.bam
  samtools sort $1_B4.sam -o $1_B4.sorted.bam
  samtools sort $1_B5.sam -o $1_B5.sorted.bam
  samtools sort $1_B6.sam -o $1_B6.sorted.bam
  samtools sort $1_B7.sam -o $1_B7.sorted.bam
  samtools sort $1_B8.sam -o $1_B8.sorted.bam

  samtools index $1_B1.sorted.bam
  samtools index $1_B2.sorted.bam
  samtools index $1_B3.sorted.bam
  samtools index $1_B4.sorted.bam
  samtools index $1_B5.sorted.bam
  samtools index $1_B6.sorted.bam
  samtools index $1_B7.sorted.bam
  samtools index $1_B8.sorted.bam 
 
  samtools depth $1_B1.sorted.bam >> $1.depth
  samtools depth $1_B2.sorted.bam >> $1.depth
  samtools depth $1_B3.sorted.bam >> $1.depth
  samtools depth $1_B4.sorted.bam >> $1.depth
  samtools depth $1_B5.sorted.bam >> $1.depth
  samtools depth $1_B6.sorted.bam >> $1.depth
  samtools depth $1_B7.sorted.bam >> $1.depth
  samtools depth $1_B8.sorted.bam >> $1.depth

  SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]:-$0}"; )" &> /dev/null && pwd 2> /dev/null; )";
  
  cat $SCRIPT_DIR/../db/dataBaseFLU2026_V1/B_segment1.fst | grep ">" | cut -f2 -d ">" > ${1}_B_segment1.AC
  cat $SCRIPT_DIR/../db/dataBaseFLU2026_V1/B_segment2.fst | grep ">" | cut -f2 -d ">" > ${1}_B_segment2.AC
  cat $SCRIPT_DIR/../db/dataBaseFLU2026_V1/B_segment3.fst | grep ">" | cut -f2 -d ">" > ${1}_B_segment3.AC
  cat $SCRIPT_DIR/../db/dataBaseFLU2026_V1/B_segment4.fst | grep ">" | cut -f2 -d ">" > ${1}_B_segment4.AC
  cat $SCRIPT_DIR/../db/dataBaseFLU2026_V1/B_segment5.fst | grep ">" | cut -f2 -d ">" > ${1}_B_segment5.AC
  cat $SCRIPT_DIR/../db/dataBaseFLU2026_V1/B_segment6.fst | grep ">" | cut -f2 -d ">" > ${1}_B_segment6.AC
  cat $SCRIPT_DIR/../db/dataBaseFLU2026_V1/B_segment7.fst | grep ">" | cut -f2 -d ">" > ${1}_B_segment7.AC
  cat $SCRIPT_DIR/../db/dataBaseFLU2026_V1/B_segment8.fst | grep ">" | cut -f2 -d ">" > ${1}_B_segment8.AC

  python $SCRIPT_DIR/bam2consensus.py $(echo $1)_B1 ${1}_B_segment1.AC 3000
  python $SCRIPT_DIR/bam2consensus.py $(echo $1)_B2 ${1}_B_segment2.AC 3000
  python $SCRIPT_DIR/bam2consensus.py $(echo $1)_B3 ${1}_B_segment3.AC 3000

  python $SCRIPT_DIR/bam2consensus.py $(echo $1)_B4 ${1}_B_segment4.AC 2500
  python $SCRIPT_DIR/bam2consensus.py $(echo $1)_B5 ${1}_B_segment5.AC 2500
  python $SCRIPT_DIR/bam2consensus.py $(echo $1)_B6 ${1}_B_segment6.AC 2500

  python $SCRIPT_DIR/bam2consensus.py $(echo $1)_B7 ${1}_B_segment7.AC 2000
  python $SCRIPT_DIR/bam2consensus.py $(echo $1)_B8 ${1}_B_segment8.AC 2000
  
  python $SCRIPT_DIR/getBestAss.py $(echo $1)_B1.fasta > $(echo $1)_B1.fst
  python $SCRIPT_DIR/cropN.py $(echo $1)_B1.fst > $(echo $1).fa

  python $SCRIPT_DIR/getBestAss.py $(echo $1)_B2.fasta > $(echo $1)_B2.fst
  python $SCRIPT_DIR/cropN.py $(echo $1)_B2.fst >> $(echo $1).fa

  python $SCRIPT_DIR/getBestAss.py $(echo $1)_B3.fasta > $(echo $1)_B3.fst
  python $SCRIPT_DIR/cropN.py $(echo $1)_B3.fst >> $(echo $1).fa

  python $SCRIPT_DIR/getBestAss.py $(echo $1)_B4.fasta > $(echo $1)_B4.fst
  python $SCRIPT_DIR/cropN.py $(echo $1)_B4.fst >> $(echo $1).fa

  python $SCRIPT_DIR/getBestAss.py $(echo $1)_B5.fasta > $(echo $1)_B5.fst
  python $SCRIPT_DIR/cropN.py $(echo $1)_B5.fst >> $(echo $1).fa

  python $SCRIPT_DIR/getBestAss.py $(echo $1)_B6.fasta > $(echo $1)_B6.fst
  python $SCRIPT_DIR/cropN.py $(echo $1)_B6.fst >> $(echo $1).fa

  python $SCRIPT_DIR/getBestAss.py $(echo $1)_B7.fasta > $(echo $1)_B7.fst
  python $SCRIPT_DIR/cropN.py $(echo $1)_B7.fst >> $(echo $1).fa
  
  python $SCRIPT_DIR/getBestAss.py $(echo $1)_B8.fasta > $(echo $1)_B8.fst
  python $SCRIPT_DIR/cropN.py $(echo $1)_B8.fst >> $(echo $1).fa

