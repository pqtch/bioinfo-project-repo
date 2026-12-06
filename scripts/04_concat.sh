#!/bin/bash

#################################################
##### Step 04 - Partitioned concatenation #######
##### tree (IQ-TREE) ############################
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: infers one ML tree from all the alignments together, with a separate model for each locus
### reads:   results/02_mafft/*_aligned.fasta; results/03_gene_trees/ (sum_logL.txt, best_models.tsv); THREADS and SEED from config.sh
### writes:  results/04_concat/
### software: IQ-TREE 3.1.4 tested (command iqtree3, iqtree2 or iqtree); the version used is written to results/04_concat/versions.txt
### install:  conda install -c conda-forge -c bioconda iqtree
### run:      bash scripts/04_concat.sh   (on erdos, after conda activate bioinformatics, after step 03)

set -euo pipefail

### move to the repository root, so every path below is repo-relative
cd "$(dirname "$0")/.."

### load the group's settings (threads, seed)
source config.sh

### create the output directory for this step
OUT="results/04_concat"
mkdir -p "$OUT"

### find the IQ-TREE command: conda installs it as iqtree3, iqtree2 or iqtree depending on the version
IQTREE=$(command -v iqtree3 || command -v iqtree2 || command -v iqtree || true)
if [ -z "$IQTREE" ]; then
    echo "IQ-TREE not found: install it with conda install -c conda-forge -c bioconda iqtree" >&2
    exit 1
fi

### record the tool version this run used
"$IQTREE" --version | head -n 1 | tee "$OUT/versions.txt"

### stop if step 03 has not been run (its sum of gene-tree log-likelihoods is compared below)
if [ ! -s results/03_gene_trees/sum_logL.txt ]; then
    echo "results/03_gene_trees/sum_logL.txt not found: run scripts/03_gene_trees.sh first" >&2
    exit 1
fi

###########################################
##### gather the alignments in a folder ###
###########################################

### IQ-TREE's -p reads every file in a folder as one partition, so the folder must hold the alignments and nothing else
### (emptied first, so an alignment from an earlier run cannot slip in)
rm -rf "$OUT/alignments"
mkdir -p "$OUT/alignments"
cp results/02_mafft/*_aligned.fasta "$OUT/alignments/"

### count the alignments in the folder (should equal the number of loci)
ls "$OUT/alignments" | wc -l

###################################
##### partitioned ML tree #########
###################################

### infer one ML tree from all the alignments; IQ-TREE's screen report is the same as concat.log, so it is not printed
### -p: one partition per file in the folder; all partitions share one tree, each with its own model and its own rate (branch lengths scaled per partition)
### -m MFP: ModelFinder picks the best model for each partition by BIC (no merging of partitions)
### -B 1000: ultrafast bootstrap with 1000 replicates; -bnni: refines each bootstrap tree by NNI
### -T: CPU threads; --seed: fixed random seed, so a re-run gives the same tree
### --prefix: names every output file concat.*; -redo: overwrite the outputs of an earlier run
"$IQTREE" -p "$OUT/alignments" -m MFP -B 1000 -bnni -T "$THREADS" --seed "$SEED" --prefix "$OUT/concat" -redo > /dev/null
echo "finished concatenation tree"

##############################
##### inspect the output #####
##############################

### show the concatenation tree (Newick, UFBoot support on the branches)
cat "$OUT/concat.treefile"

### record IQ-TREE's warnings, each distinct line with how often it appears (|| true: grep fails when there are none)
printf "count\twarning\n" > "$OUT/warnings.tsv"
grep '^WARNING' "$OUT/concat.log" | sort | uniq -c | awk '{ n = $1; sub(/^ *[0-9]+ /, ""); print n "\t" $0 }' >> "$OUT/warnings.tsv" || true
cat "$OUT/warnings.tsv"

### compare the concatenation log-likelihood with the sum of the gene-tree log-likelihoods from step 03
### (the number after "BEST SCORE FOUND :" in concat.log; the difference should be positive: the sum is higher,
### because the concatenation forces every locus onto one tree)
concat_logL=$(awk -F' : ' '/BEST SCORE FOUND/ { score = $2 } END { print score }' "$OUT/concat.log")
if [ -z "$concat_logL" ]; then
    echo "no BEST SCORE FOUND line in $OUT/concat.log" >&2
    exit 1
fi
sum_logL=$(cat results/03_gene_trees/sum_logL.txt)
printf "concat_logL\tsum_gene_logL\tdifference\n" > "$OUT/logL_comparison.tsv"
awk -v c="$concat_logL" -v s="$sum_logL" 'BEGIN { printf "%s\t%s\t%.4f\n", c, s, s - c }' >> "$OUT/logL_comparison.tsv"
column -t "$OUT/logL_comparison.tsv"

### warn if the difference has the wrong sign (different alignments, or a search that failed to find the best tree)
awk -F'\t' 'NR == 2 && $3 <= 0 { print "WARNING: the sum of the gene-tree logLs is not higher than the concatenation logL" > "/dev/stderr" }' "$OUT/logL_comparison.tsv"

### compare the model chosen for each partition with the model chosen for its gene tree in step 03
### (each line after "charpartition" in concat.best_scheme.nex reads "<model>: <locus>_aligned.fasta,"; blank if not found)
printf "locus\tgene_tree_model\tconcat_model\tsame\n" > "$OUT/models_compared.tsv"
for file in results/02_mafft/*_aligned.fasta; do
    locus=$(basename "$file" _aligned.fasta)
    gene_model=$(awk -F'\t' -v locus="$locus" '$1 == locus { print $2 }' results/03_gene_trees/best_models.tsv)
    concat_model=$(awk -v name="${locus}_aligned" '/charpartition/ { p = 1; next } p && index($0, name) { sub(/^[ \t]+/, ""); sub(/:.*/, ""); print; exit }' "$OUT/concat.best_scheme.nex")
    same=$([ "$gene_model" = "$concat_model" ] && echo yes || echo no)
    printf "%s\t%s\t%s\t%s\n" "$locus" "$gene_model" "$concat_model" "$same" >> "$OUT/models_compared.tsv"
done
column -t "$OUT/models_compared.tsv"

### stop if a partition's model could not be read (IQ-TREE changed the format of concat.best_scheme.nex)
awk -F'\t' 'NR > 1 && $3 == "" { print "no model for " $1 " in concat.best_scheme.nex" > "/dev/stderr"; bad = 1 } END { exit bad }' "$OUT/models_compared.tsv"
