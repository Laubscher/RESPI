#!/usr/bin/env python3
import sys

if len(sys.argv) != 4:
    raise SystemExit("Usage: select_best_consensus.py <input.fasta> <output.fasta> <new_header>")

input_path, output_path, new_header = sys.argv[1:]
records = []
header = None
sequence = []

with open(input_path) as handle:
    for raw in handle:
        line = raw.strip()
        if not line:
            continue
        if line.startswith(">"):
            if header is not None:
                records.append((header, "".join(sequence)))
            header = line[1:]
            sequence = []
        else:
            sequence.append(line)
    if header is not None:
        records.append((header, "".join(sequence)))

if not records:
    raise SystemExit(f"No FASTA record found in {input_path}")

_, best = max(records, key=lambda item: len(item[1]) - item[1].upper().count("N"))
best = best.upper().strip("N")
if not best:
    best = "N"

with open(output_path, "w") as out:
    out.write(f">{new_header}\n{best}\n")
