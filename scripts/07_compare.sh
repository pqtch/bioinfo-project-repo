#!/bin/bash

#################################################
##### Step 07 - Compare the trees: RF distance ##
##### and the focal-taxa vote (Bio.Phylo) #######
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: measures how far apart the concatenation and ASTRAL trees are (Robinson-Foulds distance),
###                      and asks every tree which two of the three focal taxa are closest
### reads:   results/03_gene_trees/*.treefile; results/06_plot/concat_rooted.nwk and astral_rooted.nwk; OUTGROUP and FOCAL_TAXA from config.sh
### writes:  results/07_compare/
### software: Python 3 with Biopython (scripts/07_compare_trees.py); gotree for a second RF computation; versions written to results/07_compare/versions.txt
### install:  conda install -c conda-forge -c bioconda biopython gotree
### run:      bash scripts/07_compare.sh   (on erdos, after conda activate bioinformatics, after step 06)

set -euo pipefail

### move to the repository root, so every path below is repo-relative
cd "$(dirname "$0")/.."

### load the group's settings (outgroup, focal taxa)
source config.sh

### create the output directory for this step
OUT="results/07_compare"
mkdir -p "$OUT"

### stop if a tool is missing
if ! command -v gotree > /dev/null; then
    echo "gotree not found: install it with conda install -c conda-forge -c bioconda gotree" >&2
    exit 1
fi
if ! python3 -c "import Bio" 2> /dev/null; then
    echo "Biopython not found: install it with conda install -c conda-forge biopython" >&2
    exit 1
fi

### stop if step 06 has not been run
for tree in results/06_plot/concat_rooted.nwk results/06_plot/astral_rooted.nwk; do
    if [ ! -s "$tree" ]; then
        echo "$tree not found: run scripts/06_plot.sh first" >&2
        exit 1
    fi
done

### stop unless FOCAL_TAXA names exactly three taxa
if [ "$(echo $FOCAL_TAXA | wc -w)" -ne 3 ]; then
    echo "FOCAL_TAXA in config.sh must name exactly three taxa" >&2
    exit 1
fi

### record the versions this run used (gotree's own version command may print nothing; conda knows it)
{
    python3 -c "import sys, Bio; print('python', sys.version.split()[0]); print('biopython', Bio.__version__)"
    echo "gotree $(conda list gotree 2> /dev/null | awk '$1 == "gotree" { print $2 }')"
} | tee "$OUT/versions.txt"

##########################################
##### check the comparison logic first ###
##########################################

### run the script's self-test: small trees with known answers (stops here if one fails)
python3 scripts/07_compare_trees.py --self-test

###################################################
##### RF distances and the focal-taxa vote ########
###################################################

### compare the trees (each read as rooted on the outgroup) and write the tables listed below
### --focal: the three taxa of the research question ($FOCAL_TAXA unquoted, so each name is a separate argument)
### --lengths: each locus's alignment sites (step 02), added to the vote tables: concatenation weighs a locus by its sites
python3 scripts/07_compare_trees.py --gene-trees results/03_gene_trees --concat results/06_plot/concat_rooted.nwk --astral results/06_plot/astral_rooted.nwk --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --out "$OUT" --lengths results/02_mafft/alignment_lengths.tsv

### the same RF distance from gotree (class 25), as a second, independent count
### -i: the reference tree; -c: the tree compared with it; --rf: report the RF distance
gotree compare trees --rf -i results/06_plot/concat_rooted.nwk -c results/06_plot/astral_rooted.nwk > "$OUT/rf_gotree.txt"

##############################
##### inspect the output #####
##############################

### RF distance between the concatenation and ASTRAL trees, from both programs
column -t "$OUT/rf.tsv"
cat "$OUT/rf_gotree.txt"

### every clade of either tree and its support in each
column -t "$OUT/clades_compared.tsv"

### each gene tree's distance to the two trees
column -t "$OUT/gene_tree_rf.tsv"

### the vote of every tree, and the tally of the gene trees (adds up to the number of gene trees)
column -t "$OUT/focal_votes.tsv"
column -t "$OUT/focal_tally.tsv"
