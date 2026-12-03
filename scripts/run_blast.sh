
#!/bin/bash
set -euo pipefail

# Required software:
# - Conda
# - BLAST+ (blastn and makeblastdb)
# - NCBI Datasets CLI (datasets)
# - unzip
#
# To create the Conda environment:
# conda create -n phylo-tools -c conda-forge -c bioconda blast ncbi-datasets-cli -y
#
# Activate the environment:
# conda activate phylo-tools

# Check that required programs are available.
for program in blastn makeblastdb datasets unzip; do
    if ! command -v "$program" >/dev/null 2>&1; then
        echo "Error: $program is not installed or not available in PATH."
        echo "Please install the required dependencies and activate your Conda environment."
        exit 1
    fi
done

BASE="$HOME/bioinformatics"
INPUT="$BASE/input/bioinformatics-project-data"
DATABASE="$BASE/blast/database"
RESULTS="$HOME/bioinfo-project-repo/results/sequence_identification_and_alignment/blast"

CDS="$DATABASE/mouse_GRCm39/ncbi_dataset/data/GCF_000001635.27/cds_from_genomic.fna"
DB="$DATABASE/mouse_cds_db"

# Check that input files exist.
if [ ! -d "$INPUT" ]; then
    echo "Error: Input directory not found: $INPUT"
    exit 1
fi

mkdir -p "$DATABASE" "$RESULTS"

# Download and extract the mouse CDS reference.
if [ ! -f "$CDS" ]; then
    cd "$DATABASE"
    if [ ! -f mouse_GRCm39_cds.zip ]; then
        datasets download genome accession GCF_000001635.27 \
            --include cds \
            --filename mouse_GRCm39_cds.zip
    fi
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

echo "BLAST analysis complete."
