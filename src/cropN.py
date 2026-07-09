#!/usr/bin/env python3

import os
import sys


def read_fasta(path):
    header = None
    sequence = []

    with open(path) as handle:
        for line in handle:
            line = line.strip()

            if not line:
                continue

            if line.startswith(">"):
                if header is not None:
                    yield header, "".join(sequence)

                header = line[1:]
                sequence = []
            else:
                sequence.append(line)

    if header is not None:
        yield header, "".join(sequence)


if len(sys.argv) != 2:
    raise SystemExit("Usage: cropN.py <input.fasta>")

input_file = sys.argv[1]

# Keep only the sample/segment filename in the FASTA header.
# Example:
# /path/output/test/test_A8.fst -> test_A8
sequence_name = os.path.basename(input_file).rsplit(".", 1)[0]

for _, sequence in read_fasta(input_file):
    sequence = sequence.upper().strip("N")

    if sequence:
        print(f">{sequence_name}")
        print(sequence)
