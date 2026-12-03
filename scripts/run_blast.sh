
#!/bin/bash
set -euo pipefail

# Required software: BLAST+ and NCBI Datasets CLI
# Install with:
# conda install -c conda-forge -c bioconda blast ncbi-datasets-cli -y

REPO="$HOME/bioinfo-project-repo"
INPUT="$REPO/data/raw"
DATABASE="$HOME/bioinformatics/blast/database"
RESULTS="$REPO/results/sequence_identification_and_alignment/blast"

CDS="$DATABASE/mouse_GRCm39/ncbi_dataset/data/GCF_000001635.27/cds_from_genomic.fna"
DB="$DATABASE/mouse_cds_db"

mkdir -p "$DATABASE" "$RESULTS"

# Download and extract the mouse CDS reference if needed.
if [ ! -f "$CDS" ]; then
    cd "$DATABASE"
    datasets download genome accession GCF_000001635.27 \
        --include cds \
        --filename mouse_GRCm39_cds.zip
    unzip -o mouse_GRCm39_cds.zip -d mouse_GRCm39
fi

# Build the local nucleotide BLAST database if needed.
if [ ! -f "${DB}.nin" ]; then
    makeblastdb \
        -in "$CDS" \
        -dbtype nucl \
        -out "$DB" \
        -parse_seqids
fi

# Run BLAST for each locus.
for i in {51..60}; do
    blastn \
        -query "$INPUT/locus_${i}.fasta" \
        -db "$DB" \
        -task blastn \
        -out "$RESULTS/locus_${i}_blast.txt"

    awk '/^Query=/{q=$0; hit=0; next} q!="" && !hit && /\[gene=/{print q "\t" $0; hit=1}' \
        "$RESULTS/locus_${i}_blast.txt" \
        > "$RESULTS/locus_${i}_top_hits.txt"

    echo "Finished locus ${i}"
done
