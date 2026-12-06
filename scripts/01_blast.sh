#!/bin/bash

#################################################
##### Step 01 - Identify the loci (BLAST) #######
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: names the gene in each locus by searching every sequence against a reference genome's coding sequences
### reads:   data/raw/*.fasta; BLAST_REF_ACCESSION, BLAST_DB_DIR, THREADS from config.sh
### writes:  results/01_blast/ (and, once, the BLAST database in BLAST_DB_DIR, outside the repo)
### software: BLAST+ and NCBI Datasets CLI; the versions used are written to results/01_blast/versions.txt
### install:  conda install -c conda-forge -c bioconda blast ncbi-datasets-cli unzip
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

#################################################
##### each species' best hit, in every locus ####
#################################################

### for each locus: list every species in the FASTA file and its best hit (its first row; BLAST sorts
### each query's hits best first), with the gene read from the hit's [gene=...] tag;
### a species with no hit at all gets gene "none" and empty columns
### note: a hit can cover only part of a sequence, so pident and length describe that part
printf "locus\tspecies\tgene\tpident\tlength\tevalue\tbitscore\n" > "$OUT/species_best_hits.tsv"
for file in "$DATA_DIR"/*.fasta; do
    locus=$(basename "$file" .fasta)
    awk -F'\t' -v locus="$locus" '
        FNR == NR {
            if (/^>/) { sp = substr($0, 2); sub(/[ \t].*/, "", sp); order[++n] = sp }
            next
        }
        !($1 in row) {
            gene = "none"
            if (match($7, /\[gene=[^]]+\]/)) gene = substr($7, RSTART + 6, RLENGTH - 7)
            row[$1] = gene "\t" $3 "\t" $4 "\t" $5 "\t" $6
        }
        END {
            for (i = 1; i <= n; i++) print locus "\t" order[i] "\t" ((order[i] in row) ? row[order[i]] : "none\t\t\t\t")
        }' "$file" "$OUT/${locus}_blast.tsv" >> "$OUT/species_best_hits.tsv"
done

######################################
##### name the gene of each locus ####
######################################

### from the species table: the gene of each locus is the one most of its species hit best;
### species_agreeing counts them, other_genes lists any species whose best hit is another gene ("-" if none)
### (the table is read twice: the first pass counts the votes, the second finds the species that disagree)
printf "locus\tgene\tspecies_agreeing\tother_genes\n" > "$OUT/gene_identifications.tsv"
awk -F'\t' '
    FNR == 1 { next }
    FNR == NR {
        if (!($1 in total)) order[++k] = $1
        total[$1]++
        if (!(($1, $3) in votes)) genes[$1] = genes[$1] " " $3
        votes[$1, $3]++
        next
    }
    {
        if (!($1 in best)) {
            m = split(genes[$1], g, " "); best[$1] = g[1]
            for (i = 2; i <= m; i++) if (votes[$1, g[i]] > votes[$1, best[$1]]) best[$1] = g[i]
        }
        if ($3 != best[$1]) other[$1] = other[$1] (other[$1] == "" ? "" : ",") $2 ":" $3
    }
    END {
        for (i = 1; i <= k; i++) {
            L = order[i]
            print L "\t" best[L] "\t" votes[L, best[L]] "/" total[L] "\t" (other[L] == "" ? "-" : other[L])
        }
    }' "$OUT/species_best_hits.tsv" "$OUT/species_best_hits.tsv" >> "$OUT/gene_identifications.tsv"

##############################
##### inspect the output #####
##############################

### count the BLAST tables (should equal the number of loci)
ls "$OUT"/*_blast.tsv | wc -l

### count the rows of the species table (should equal loci x species)
tail -n +2 "$OUT/species_best_hits.tsv" | wc -l

### show the gene table; every species should agree (e.g. 10/10), or other_genes names the ones that do not
column -t "$OUT/gene_identifications.tsv"
