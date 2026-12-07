#!/bin/bash

#################################################
##### Step 05 - Species tree under the ##########
##### multispecies coalescent (ASTRAL) ##########
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: estimates one species tree from the ML gene trees of step 03, and scores the concatenation tree of step 04 against them
### reads:   results/03_gene_trees/*.treefile; results/04_concat/concat.treefile
### writes:  results/05_astral/
### software: ASTRAL-III (bioconda package astral-tree, command astral); the version used is written to results/05_astral/versions.txt
### install:  conda install -c conda-forge -c bioconda astral-tree
### run:      bash scripts/05_astral.sh   (on erdos, after conda activate bioinformatics, after steps 03 and 04)

set -euo pipefail

### move to the repository root, so every path below is repo-relative
cd "$(dirname "$0")/.."

### create the output directory for this step
OUT="results/05_astral"
mkdir -p "$OUT"

### stop if ASTRAL is not installed
if ! command -v astral > /dev/null; then
    echo "astral not found: install it with conda install -c conda-forge -c bioconda astral-tree" >&2
    exit 1
fi

### stop if step 03 or step 04 has not been run
if ! ls results/03_gene_trees/*.treefile > /dev/null 2>&1; then
    echo "no gene trees in results/03_gene_trees/: run scripts/03_gene_trees.sh first" >&2
    exit 1
fi
if [ ! -s results/04_concat/concat.treefile ]; then
    echo "results/04_concat/concat.treefile not found: run scripts/04_concat.sh first" >&2
    exit 1
fi

###################################
##### gather the gene trees #######
###################################

### put the ML gene trees in one file, one Newick tree per line (ASTRAL's input)
cat results/03_gene_trees/*.treefile > "$OUT/gene_trees.nwk"

### count the gene trees (should equal the number of loci)
wc -l < "$OUT/gene_trees.nwk"

###################################
##### ASTRAL species tree #########
###################################

### estimate the species tree; ASTRAL writes its progress and scores to the screen's error stream, kept as astral.log
### -i: the gene trees; -o: the species tree, with local posterior probabilities (LPP, 0-1) as branch support
astral -i "$OUT/gene_trees.nwk" -o "$OUT/astral.nwk" 2> "$OUT/astral.log"
echo "finished ASTRAL tree"

### the same search with full annotations on every branch, for reading the quartet support of each arrangement
### -t 2: each branch gets q1, q2, q3 (share of gene-tree quartets that support the tree's arrangement and the two alternatives),
###       pp1, pp2, pp3 (the posterior probability of each) and EN (the effective number of gene trees around that branch)
astral -i "$OUT/gene_trees.nwk" -o "$OUT/astral_annotated.nwk" -t 2 2> "$OUT/astral_annotated.log"
echo "finished annotated ASTRAL tree"

### score the concatenation tree of step 04 against the same gene trees, without searching
### -q: score this tree's topology instead of searching; the output is that tree with ASTRAL's branch lengths and LPP
astral -q results/04_concat/concat.treefile -i "$OUT/gene_trees.nwk" -o "$OUT/concat_scored.nwk" 2> "$OUT/concat_scored.log"
echo "finished scoring the concatenation tree"

##############################
##### inspect the output #####
##############################

### record the ASTRAL version from its log ("This is ASTRAL version ...")
grep -m 1 -o 'ASTRAL version [^ ]*' "$OUT/astral.log" | tee "$OUT/versions.txt" || echo "ASTRAL version not found in astral.log" | tee "$OUT/versions.txt"

### show the species tree (Newick; unrooted, drawn from an arbitrary taxon; LPP on the branches)
cat "$OUT/astral.nwk"

### stop unless the species tree has exactly the taxa of the gene trees
### (a taxon name follows "(" or "," in Newick; the annotations of -t 2 are quoted after ")", so they are not picked up)
grep -oE '[(,][A-Za-z][A-Za-z0-9_.]*' "$OUT/gene_trees.nwk" | tr -d '(,' | sort -u > "$OUT/taxa_gene_trees.txt"
grep -oE '[(,][A-Za-z][A-Za-z0-9_.]*' "$OUT/astral.nwk" | tr -d '(,' | sort -u > "$OUT/taxa_astral.txt"
if ! diff "$OUT/taxa_gene_trees.txt" "$OUT/taxa_astral.txt"; then
    echo "the ASTRAL tree does not have the same taxa as the gene trees" >&2
    exit 1
fi
wc -l < "$OUT/taxa_astral.txt"

### record the normalized quartet score of each tree: the share of all gene-tree quartets that the tree agrees with (0-1)
### (the last "normalized quartet score" line of each log; the script stops if one is missing)
printf "tree\tnormalized_quartet_score\n" > "$OUT/quartet_scores.tsv"
for name in astral concat_scored; do
    score=$(grep -i 'normalized quartet score' "$OUT/${name}.log" | tail -n 1 | grep -oE '[0-9]+(\.[0-9]+)?([eE]-?[0-9]+)?$' || true)
    if [ -z "$score" ]; then
        echo "no normalized quartet score in $OUT/${name}.log" >&2
        exit 1
    fi
    printf "%s\t%s\n" "${name%_scored}" "$score" >> "$OUT/quartet_scores.tsv"
done
column -t "$OUT/quartet_scores.tsv"

### record ASTRAL's warnings and errors, each distinct line with how often it appears (|| true: grep fails when there are none)
### ASTRAL words its main warning "You may want to ignore posterior probabilities ... of the following branch", one per branch
### whose support rests on few genes; the branch's taxa are on the next line of the log
printf "log\tcount\twarning\n" > "$OUT/warnings.tsv"
for name in astral astral_annotated concat_scored; do
    grep -iE 'warn|error|you may want to ignore' "$OUT/${name}.log" | sort | uniq -c | awk -v lg="$name" '{ n = $1; sub(/^ *[0-9]+ /, ""); print lg "\t" n "\t" $0 }' >> "$OUT/warnings.tsv" || true
done
cat "$OUT/warnings.tsv"
