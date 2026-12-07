#!/bin/bash

#################################################
##### Step 06 - Plot the concatenation and ######
##### species trees, rooted (gotree, Bio.Phylo) #
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: roots the concatenation tree and the ASTRAL tree on the outgroup and draws each with its support values
### reads:   results/04_concat/concat.treefile; results/05_astral/astral.nwk; OUTGROUP and FOCAL_TAXA from config.sh
### writes:  results/06_plot/
### software: gotree (rooting), Python 3 with Biopython and matplotlib (drawing, scripts/06_plot_trees.py); versions written to results/06_plot/versions.txt
### install:  conda install -c conda-forge -c bioconda gotree biopython matplotlib
### run:      bash scripts/06_plot.sh   (on erdos, after conda activate bioinformatics, after steps 04 and 05)

set -euo pipefail

### move to the repository root, so every path below is repo-relative
cd "$(dirname "$0")/.."

### load the group's settings (outgroup, focal taxa)
source config.sh

### create the output directory for this step
OUT="results/06_plot"
mkdir -p "$OUT"

### stop if a tool is missing
if ! command -v gotree > /dev/null; then
    echo "gotree not found: install it with conda install -c conda-forge -c bioconda gotree" >&2
    exit 1
fi
if ! python3 -c "import Bio, matplotlib" 2> /dev/null; then
    echo "Biopython or matplotlib not found: install them with conda install -c conda-forge biopython matplotlib" >&2
    exit 1
fi

### stop if step 04 or step 05 has not been run
for tree in results/04_concat/concat.treefile results/05_astral/astral.nwk; do
    if [ ! -s "$tree" ]; then
        echo "$tree not found: run the step that writes it first" >&2
        exit 1
    fi
done

### record the versions this run used
{
    ### (gotree's own version command printed nothing on erdos; conda knows the version it installed)
    echo "gotree $(conda list gotree 2> /dev/null | awk '$1 == "gotree" { print $2 }')"
    python3 -c "import sys, Bio, matplotlib; print('python', sys.version.split()[0]); print('biopython', Bio.__version__); print('matplotlib', matplotlib.__version__)"
} | tee "$OUT/versions.txt"

################################
##### root on the outgroup #####
################################

### root each tree on the outgroup: the root goes on the outgroup's branch, so the outgroup is sister to all other taxa
### (both trees were inferred unrooted; rooting changes how they are read, not their topology or support)
gotree reroot outgroup -i results/04_concat/concat.treefile "$OUTGROUP" > "$OUT/concat_rooted.nwk"
gotree reroot outgroup -i results/05_astral/astral.nwk "$OUTGROUP" > "$OUT/astral_rooted.nwk"

### show the rooted trees (Newick)
cat "$OUT/concat_rooted.nwk" "$OUT/astral_rooted.nwk"

##########################
##### draw the trees #####
##########################

### draw each rooted tree as PNG and PDF and write its supports to a table (scripts/06_plot_trees.py; it stops if a tree is not rooted on the outgroup)
### --support: what the branch labels are, UFBoot (0-100) or local posterior probability (0-1)
### --focal: the research question's taxa, drawn in colour ($FOCAL_TAXA unquoted, so each name is a separate argument)
### --cladogram: every branch drawn one unit long, so both support figures have the same layout and every label has room
###   (the concatenation tree's internal branches are too short to label at scale; ASTRAL's tree has no terminal lengths)
### --no-support: the third figure shows the concatenation tree's branch lengths to scale, without support values
python3 scripts/06_plot_trees.py --tree "$OUT/concat_rooted.nwk" --out "$OUT/concat_tree" --title "Partitioned concatenation ML tree (IQ-TREE)" --support ufboot --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --cladogram
python3 scripts/06_plot_trees.py --tree "$OUT/astral_rooted.nwk" --out "$OUT/astral_tree" --title "ASTRAL species tree" --support lpp --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --cladogram
python3 scripts/06_plot_trees.py --tree "$OUT/concat_rooted.nwk" --out "$OUT/concat_tree_lengths" --title "Partitioned concatenation ML tree (IQ-TREE)" --support ufboot --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --no-support

##############################
##### inspect the output #####
##############################

### list the figures (should be six: a PNG and a PDF for each of the three figures)
ls "$OUT"/*.png "$OUT"/*.pdf

### show each tree's clades with their support
for name in concat_tree astral_tree; do
    echo "${name}:"
    column -t "$OUT/${name}_supports.tsv"
done
