#!/bin/bash

SCRIPT_DIR="$( cd -- "$( dirname -- "${BASH_SOURCE[0]:-$0}"; )" &> /dev/null && pwd 2> /dev/null; )";

CPU=10

THRESHOLD=10  #minimum depth for final consensus

minimap2 -t $CPU -ax map-ont $1.fa $1.fastq  > $(echo $1)_RE.sam   # REmapping

  grep ">" $1.fa | cut -f2 -d ">" > $(echo $1)_RE.AC

  #grep "@SQ" $(echo $1)_RE.sam | cut -f2 -d ":" | cut -f1 > $(echo $1)_RE.AC  # on récupère les AC 

  maxLen=$(grep "^@SQ" $1_RE.sam | cut -f3 -d ":" | cut -f1  | sort -n -r | head -1) # on récupère la longueur max

  maxLen=$(( $maxLen + 100 ))


  samtools sort $(echo $1)_RE.sam -o $(echo $1)_RE.sorted1.bam




  echo "test"

  samtools index $(echo $1)_RE.sorted1.bam


  #samtools view -bq 40 $(echo $1)_RE.sorted1.bam > $(echo $1)_RE.sorted.bam

  samtools view -bq 40 $(echo $1)_RE.sorted1.bam > $(echo $1)_RE.filtered2.bam


#version samtools ?


  /usr/local/bin/samtools view -e 'length(seq)>800' -O BAM -o $(echo $1)_RE.filtered.bam $(echo $1)_RE.filtered2.bam

  samtools sort $(echo $1)_RE.filtered.bam -o $(echo $1)_RE.sorted.bam


  samtools index $(echo $1)_RE.sorted.bam

  samtools depth $(echo $1)_RE.sorted.bam >> $(echo $1)_RE.depth

  bash $SCRIPT_DIR/bam2consensusIVA.sh $(echo $1)_RE $(echo $1)_RE.AC $CPU $THRESHOLD

 
  #python $SCRIPT_DIR/getBestAss.py $(echo $1).fasta > $(echo $1).fst

  python $SCRIPT_DIR/cropN2.py $(echo $1)_RE.fasta >> $(echo $1)_RE.fa


































