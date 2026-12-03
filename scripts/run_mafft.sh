
#!/bin/bash
set -euo pipefail

# Required software: MAFFT
# Install with: conda install -c conda-forge -c bioconda mafft -y

REPO="$HOME/bioinfo-project-repo"
INPUT="$REPO/data/raw"
OUTPUT="$REPO/results/sequence_identification_and_alignment/alignments"

mkdir -p "$OUTPUT"

# Align each locus independently.
for i in {51..60}; do
    mafft --auto \
        "$INPUT/locus_${i}.fasta" \
        > "$OUTPUT/locus_${i}_aligned.fasta"

    echo "Finished locus ${i}"
done
