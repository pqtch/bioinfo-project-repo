#!/bin/bash

#################################################
##### Step NN - <Title> (<Tool>) ################
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: <one line>
### reads:   <data/raw/*.fasta or results/MM_<previous step>/>
### writes:  results/NN_<step>/
### software: <tool> <version tested>
### install:  conda install -c bioconda -c conda-forge <package>
### run:      bash scripts/NN_<step>.sh   (on erdos, after conda activate bioinformatics)

set -euo pipefail

### move to the repository root, so every path below is repo-relative
cd "$(dirname "$0")/.."

### load the group's settings (data folder, outgroup, focal taxa, threads, seed)
source config.sh

### create the output directory for this step
OUT="results/NN_<step>"
mkdir -p "$OUT"

#############################
##### <tool or stage> #######
#############################

### <what the loop does, e.g. run <tool> on each locus>
for file in "$DATA_DIR"/*.fasta; do
    locus=$(basename "$file" .fasta)
    ### <what this command does>
    ### <one line per flag that is not obvious: --flag value means ...>
    <tool> --flag "$file" > "$OUT/${locus}_<what>.<ext>"
    echo "finished ${locus}"
done

##############################
##### inspect the output #####
##############################

### count the outputs (should equal the number of loci)
ls "$OUT"/*_<what>.<ext> | wc -l

### pull out the numbers the README reports into one file
<grep ... | tee "$OUT/<name>.txt">
