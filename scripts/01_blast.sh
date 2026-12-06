#!/bin/bash

#################################################
##### Step 01 - Identify the loci (BLAST) #######
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: names the gene in each locus by searching every sequence against a reference genome's coding sequences
### reads:   data/raw/*.fasta; BLAST_REF_ACCESSION, BLAST_DB_DIR, THREADS from config.sh
### writes:  results/01_blast/ (and, once, the BLAST database in BLAST_DB_DIR, outside the repo)
### software: BLAST+ and NCBI Datasets CLI; the versions used are written to results/01_blast/versions.txt
### install:  conda install -c bioconda -c conda-forge blast ncbi-datasets-cli unzip
### run:      bash scripts/01_blast.sh   (on erdos, after conda activate bioinformatics)

set -euo pipefail

### move to the repository root, so every path below is repo-relative
cd "$(dirname "$0")/.."

### load the group's settings (data folder, BLAST reference, threads)
source config.sh

### create the output directory for this step
OUT="results/01_blast"
mkdir -p "$OUT"

### record the tool versions this run used
blastn -version | head -1 | tee "$OUT/versions.txt"
datasets --version | tee -a "$OUT/versions.txt"

############################################
##### reference CDS and BLAST database #####
############################################

### the reference's coding sequences, and the database built from them, live outside the repo
REF_DIR="$BLAST_DB_DIR/$BLAST_REF_ACCESSION"
CDS="$REF_DIR/ncbi_dataset/data/$BLAST_REF_ACCESSION/cds_from_genomic.fna"
DB="$REF_DIR/cds_db"
mkdir -p "$REF_DIR"

### download the reference genome's coding sequences, only if they are not there yet
### --include cds means fetch only the CDS file, not the whole genome
if [ ! -f "$CDS" ]; then
    datasets download genome accession "$BLAST_REF_ACCESSION" --include cds --filename "$REF_DIR/cds.zip"
    unzip -o "$REF_DIR/cds.zip" -d "$REF_DIR"
fi

### build a nucleotide BLAST database from the CDS, only if it is not built yet
### -dbtype nucl means DNA sequences; -parse_seqids keeps the sequence IDs searchable
if [ ! -f "$DB.nin" ]; then
    makeblastdb -in "$CDS" -dbtype nucl -parse_seqids -out "$DB"
fi

################################
##### BLAST each locus #########
################################

### search every sequence of each locus against the reference CDS
for file in "$DATA_DIR"/*.fasta; do
    locus=$(basename "$file" .fasta)
    ### -task blastn: the sensitive search (short word size), better than the default megablast for other species
    ### -evalue 1e-10: keep only hits this unlikely to occur by chance
    ### -max_target_seqs 5: keep at most five reference sequences per query
    ### -outfmt 6 ...: one tab-separated row per hit, with these columns, instead of the long text report
    blastn -task blastn -query "$file" -db "$DB" -evalue 1e-10 -max_target_seqs 5 -num_threads "$THREADS" -outfmt "6 qseqid sseqid pident length evalue bitscore stitle" > "$OUT/${locus}_blast.tsv"
    echo "finished ${locus}"
done

######################################
##### name the gene of each locus ####
######################################

### for each locus: take each species' best hit (its first row), read the gene from [gene=...],
### and keep the gene most species hit best; report that gene's best identity and e-value,
### and how many species agree on it
printf "locus\tgene\ttop_hit_pident\ttop_hit_evalue\tspecies_agreeing\n" > "$OUT/gene_identifications.tsv"
for file in "$DATA_DIR"/*.fasta; do
    locus=$(basename "$file" .fasta)
    awk -F'\t' -v locus="$locus" '
        !($1 in seen) {
            seen[$1] = 1; nspecies++
            gene = "none"
            if (match($7, /\[gene=[^]]+\]/)) gene = substr($7, RSTART + 6, RLENGTH - 7)
            votes[gene]++
            if (!(gene in bits) || $6 + 0 > bits[gene] + 0) { bits[gene] = $6; pident[gene] = $3; evalue[gene] = $5 }
        }
        END {
            best = "none"
            for (g in votes) if (best == "none" || votes[g] > votes[best]) best = g
            print locus "\t" best "\t" pident[best] "\t" evalue[best] "\t" votes[best] + 0 "/" nspecies + 0
        }' "$OUT/${locus}_blast.tsv" >> "$OUT/gene_identifications.tsv"
done

##############################
##### inspect the output #####
##############################

### count the BLAST tables (should equal the number of loci)
ls "$OUT"/*_blast.tsv | wc -l

### show the gene table; every species should agree (e.g. 10/10) for each locus
column -t "$OUT/gene_identifications.tsv"
