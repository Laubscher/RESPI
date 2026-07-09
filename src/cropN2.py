#!/usr/bin/env python3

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
    raise SystemExit("Usage: cropN2.py <input.fasta>")

for header, sequence in read_fasta(sys.argv[1]):

    sequence = sequence.upper().strip("N")

    if sequence:
        print(f">{header}")
        print(sequence)
