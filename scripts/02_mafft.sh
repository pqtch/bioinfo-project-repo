#!/bin/bash

#################################################
##### Step 02 - Align each locus (MAFFT) ########
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: builds one multiple sequence alignment per locus
### reads:   data/raw/*.fasta; THREADS from config.sh
### writes:  results/02_mafft/
### software: MAFFT; the version used is written to results/02_mafft/versions.txt
### install:  conda install -c conda-forge -c bioconda mafft
### run:      bash scripts/02_mafft.sh   (on erdos, after conda activate bioinformatics)

set -euo pipefail

### move to the repository root, so every path below is repo-relative
cd "$(dirname "$0")/.."

### load the group's settings (data folder, threads)
source config.sh

### create the output directory for this step
OUT="results/02_mafft"
mkdir -p "$OUT"

### record the tool version this run used (mafft prints it to stderr)
mafft --version 2>&1 | tee "$OUT/versions.txt"

############################
##### align each locus #####
############################

### align the unaligned sequences of each locus; MAFFT's progress report goes to a log per locus
for file in "$DATA_DIR"/*.fasta; do
    locus=$(basename "$file" .fasta)
    ### --localpair --maxiterate 1000: L-INS-i, the most accurate strategy, for every locus
    ### (--auto would pick a faster, less accurate one for the longer loci, so loci would differ in method)
    ### --thread: number of CPU threads
    mafft --localpair --maxiterate 1000 --thread "$THREADS" "$file" > "$OUT/${locus}_aligned.fasta" 2> "$OUT/${locus}_mafft.log"
    echo "finished ${locus}"
done

##############################
##### inspect the output #####
##############################

### count the alignments (should equal the number of loci)
ls "$OUT"/*_aligned.fasta | wc -l

### count the sequences in each alignment (should equal the number of species)
grep -c '^>' "$OUT"/*_aligned.fasta

### record the strategy MAFFT reports for each locus (should be L-INS-i for all) (the first word of the line after "Strategy:" in the log; blank if MAFFT printed none)
printf "locus\tstrategy\n" > "$OUT/strategies.tsv"
for file in "$DATA_DIR"/*.fasta; do
    locus=$(basename "$file" .fasta)
    strategy=$(awk 'found { print $1; exit } /^Strategy:/ { found = 1 }' "$OUT/${locus}_mafft.log")
    printf "%s\t%s\n" "$locus" "$strategy" >> "$OUT/strategies.tsv"
done
column -t "$OUT/strategies.tsv"

### measure each alignment's length (number of sites) and stop if its sequences differ in length
printf "locus\tsites\n" > "$OUT/alignment_lengths.tsv"
for file in "$DATA_DIR"/*.fasta; do
    locus=$(basename "$file" .fasta)
    awk -v locus="$locus" '
        /^>/ { n++; next }
        { len[n] += length($0) }
        END {
            for (i = 2; i <= n; i++) if (len[i] != len[1]) { print locus ": sequences differ in length" > "/dev/stderr"; exit 1 }
            print locus "\t" len[1]
        }' "$OUT/${locus}_aligned.fasta" >> "$OUT/alignment_lengths.tsv"
done
column -t "$OUT/alignment_lengths.tsv"
