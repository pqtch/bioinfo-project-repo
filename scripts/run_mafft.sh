#!/bin/bash
set -euo pipefail

# Run after activating the phylo-tools conda environment.

INPUT="$HOME/bioinformatics/input/bioinformatics-project-data"
OUTPUT="$HOME/bioinfo-project-repo/results/sequence_identification_and_alignment/alignments"

mkdir -p "$OUTPUT"

command -v mafft >/dev/null

for i in {51..60}; do
    mafft --auto \
        "$INPUT/locus_${i}.fasta" \
        > "$OUTPUT/locus_${i}_aligned.fasta"

    echo "Finished locus ${i}"
done

echo "MAFFT alignment complete."
