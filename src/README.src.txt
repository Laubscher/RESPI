Illumina RESPI src

Current assumptions:
- paired-end FASTQ files are already adapter/quality trimmed
- preferred names are <prefix>_R1_001.fastq.gz and <prefix>_R2_001.fastq.gz
- fallback names with _R1/_R2 and .fastq, .fq.gz or .fq are also accepted
- minimap2 preset: sr
- the first mapping uses only the database of the selected virus and generates one permissive consensus per reference
- the consensus with the most non-N bases is retained as refined reference
- second mapping uses --secondary=no and generates the final iVar consensus

Default consensus parameters:
- nucleotide allele frequency: 0.5
- insertion/deletion frequency: 0.5
- final minimum base quality: 20
- initial minimum depth: 1
- final minimum depth: supplied with -d, default 10
- final MAPQ filter: 20

Environment overrides:
- RESPI_ILLUMINA_AF
- RESPI_ILLUMINA_INDEL_AF
- RESPI_ILLUMINA_BASEQ
- RESPI_ILLUMINA_MAPQ
- RESPI_INITIAL_DEPTH

Database paths:
- ../db/databaseFLU2026_V1/A_segment1.fst ... B_segment8.fst
- ../db/databaseCOV2026_V1/229E.fst NL63.fst OC43.fst HKU1.fst
- ../db/databaseRSV2026_V1/RSV.fst

Examples:
  src/mkCons-respi-illumina -v OC43 -t 10 -d 10 /data/sample
  src/mkCons-respi-illumina -v RSV -t 10 -d 10 /data/sample

Trimming:
- the current workflow starts from already processed FASTQ files
- the trimming interface is reserved but trim=true exits explicitly
- trimming can be added later without changing the mapping and consensus workflow
