#!/bin/bash

#################################################
##### Step 03 - ML gene trees (IQ-TREE) #########
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: picks a substitution model and infers one ML tree with ultrafast bootstrap support per locus
### reads:   results/02_mafft/*_aligned.fasta; THREADS and SEED from config.sh
### writes:  results/03_gene_trees/
### software: IQ-TREE 3.1.4 tested (command iqtree3, iqtree2 or iqtree); the version used is written to results/03_gene_trees/versions.txt
### install:  conda install -c conda-forge -c bioconda iqtree
### run:      bash scripts/03_gene_trees.sh   (on erdos, after conda activate bioinformatics)

set -euo pipefail

### move to the repository root, so every path below is repo-relative
cd "$(dirname "$0")/.."

### load the group's settings (threads, seed)
source config.sh

### create the output directory for this step
OUT="results/03_gene_trees"
mkdir -p "$OUT"

### find the IQ-TREE command: conda installs it as iqtree3, iqtree2 or iqtree depending on the version
IQTREE=$(command -v iqtree3 || command -v iqtree2 || command -v iqtree || true)
if [ -z "$IQTREE" ]; then
    echo "IQ-TREE not found: install it with conda install -c conda-forge -c bioconda iqtree" >&2
    exit 1
fi

### record the tool version this run used
"$IQTREE" --version | head -n 1 | tee "$OUT/versions.txt"

###############################
##### one tree per locus ######
###############################

### infer an ML tree for each alignment; IQ-TREE's screen report is the same as <locus>.log, so it is not printed
for file in results/02_mafft/*_aligned.fasta; do
    locus=$(basename "$file" _aligned.fasta)
    ### -m MFP: ModelFinder Plus, tests substitution models and uses the best by BIC
    ### -B 1000: ultrafast bootstrap with 1000 replicates (the minimum IQ-TREE allows)
    ### -bnni: refines each bootstrap tree by NNI, reducing UFBoot's overestimation under model violation
    ### -T: CPU threads; --seed: fixed random seed, so a re-run gives the same tree
    ### --prefix: names every output file <locus>.*; -redo: overwrite the outputs of an earlier run
    "$IQTREE" -s "$file" -m MFP -B 1000 -bnni -T "$THREADS" --seed "$SEED" --prefix "$OUT/${locus}" -redo > /dev/null
    echo "finished ${locus}"
done

##############################
##### inspect the output #####
##############################

### count the gene trees (should equal the number of loci)
ls "$OUT"/*.treefile | wc -l

### show the first gene tree (Newick, UFBoot support on the branches)
head -n 1 "$(ls "$OUT"/*.treefile | head -n 1)"

### count IQ-TREE's warnings in each log (read them in one log; || true because grep fails when no log has one)
grep -c WARNING "$OUT"/*.log || true

### record the best-fit model of each locus (the text after "Best-fit model according to BIC:" in the .iqtree report)
printf "locus\tmodel\n" > "$OUT/best_models.tsv"
for file in results/02_mafft/*_aligned.fasta; do
    locus=$(basename "$file" _aligned.fasta)
    model=$(awk -F': ' '/^Best-fit model according to BIC:/ { print $2 }' "$OUT/${locus}.iqtree")
    printf "%s\t%s\n" "$locus" "$model" >> "$OUT/best_models.tsv"
done
column -t "$OUT/best_models.tsv"

### record the log-likelihood of each ML gene tree (the number after "BEST SCORE FOUND :" in the .log)
printf "locus\tlogL\n" > "$OUT/log_likelihoods.tsv"
for file in results/02_mafft/*_aligned.fasta; do
    locus=$(basename "$file" _aligned.fasta)
    logL=$(awk -F' : ' '/BEST SCORE FOUND/ { score = $2 } END { print score }' "$OUT/${locus}.log")
    printf "%s\t%s\n" "$locus" "$logL" >> "$OUT/log_likelihoods.tsv"
done
column -t "$OUT/log_likelihoods.tsv"

### stop if any locus lacks a model or a logL (an empty value would be summed as 0)
awk -F'\t' 'NR > 1 && $2 == "" { print FILENAME ": no value for " $1 > "/dev/stderr"; bad = 1 } END { exit bad }' "$OUT/best_models.tsv" "$OUT/log_likelihoods.tsv"

### add up the gene-tree log-likelihoods (step 04 compares the concatenation logL against this sum)
awk 'NR > 1 { sum += $2 } END { printf "%.4f\n", sum }' "$OUT/log_likelihoods.tsv" | tee "$OUT/sum_logL.txt"
