#!/bin/bash

#################################################
##### Step 08 - Assemble the locus table ########
##### (awk) #####################################
##### Group 6, CISC 4020 ########################
#################################################

### what this step does: joins, for each locus, the gene (step 01), its function (docs/gene_functions.tsv), the alignment sites (step 02),
###                      and the best model and log-likelihood (step 03) into one table, as TSV and as Markdown for the README
### reads:   results/01_blast/gene_identifications.tsv; docs/gene_functions.tsv; results/02_mafft/alignment_lengths.tsv;
###          results/03_gene_trees/best_models.tsv, log_likelihoods.tsv and sum_logL.txt
### writes:  results/08_locus_table/
### software: awk (part of every Linux system)
### run:      bash scripts/08_locus_table.sh   (on erdos, after steps 01-03)

set -euo pipefail

### move to the repository root, so every path below is repo-relative
cd "$(dirname "$0")/.."

### create the output directory for this step
OUT="results/08_locus_table"
mkdir -p "$OUT"

### the input tables, each with a header row and the locus (or gene) in the first column
GENES="results/01_blast/gene_identifications.tsv"
FUNCTIONS="docs/gene_functions.tsv"
SITES="results/02_mafft/alignment_lengths.tsv"
MODELS="results/03_gene_trees/best_models.tsv"
LOGL="results/03_gene_trees/log_likelihoods.tsv"

### stop if an input is missing
### (-s: the file exists and is not empty)
for table in "$GENES" "$SITES" "$MODELS" "$LOGL" results/03_gene_trees/sum_logL.txt; do
    if [ ! -s "$table" ]; then
        echo "$table is missing or empty: run the step that writes it (or restore the committed copy: git checkout -- $table)" >&2
        exit 1
    fi
done
if [ ! -s "$FUNCTIONS" ]; then
    echo "$FUNCTIONS is missing or empty: write one row per gene (gene, function, source), with a header row" >&2
    exit 1
fi

##############################
##### join the tables ########
##############################

### join on the locus, in the order of step 01's table; awk reads each smaller table into an array first
### (FNR == 1: skip each file's header; FILENAME tells which table a line comes from)
### a locus missing from any table, or a gene with no function, stops the script with its name, rather than leaving a blank cell
awk -F'\t' -v OFS='\t' -v functions="$FUNCTIONS" -v sites="$SITES" -v models="$MODELS" -v logl="$LOGL" '
    FNR == 1 { next }
    FILENAME == functions { fn[$1] = $2; next }
    FILENAME == sites     { st[$1] = $2; next }
    FILENAME == models    { md[$1] = $2; next }
    FILENAME == logl      { ll[$1] = $2; next }
    {
        if (!($2 in fn)) { print "no function for gene " $2 " (" $1 ") in " functions > "/dev/stderr"; bad = 1 }
        if (!($1 in st) || !($1 in md) || !($1 in ll)) { print "missing sites, model or log-likelihood for " $1 > "/dev/stderr"; bad = 1 }
        rows[++n] = $1 OFS $2 OFS fn[$2] OFS $3 OFS st[$1] OFS md[$1] OFS ll[$1]
    }
    END {
        if (bad) exit 1
        print "locus", "gene", "function", "blast_species_agreeing", "sites", "best_model_bic", "logL"
        for (i = 1; i <= n; i++) print rows[i]
    }
' "$FUNCTIONS" "$SITES" "$MODELS" "$LOGL" "$GENES" > "$OUT/locus_table.tsv"

### stop unless the table has one row per locus of step 01 (rows in = rows out)
rows_in=$(tail -n +2 "$GENES" | wc -l)
rows_out=$(tail -n +2 "$OUT/locus_table.tsv" | wc -l)
if [ "$rows_in" -ne "$rows_out" ]; then
    echo "locus table has $rows_out rows, step 01 has $rows_in loci" >&2
    exit 1
fi

################################
##### Markdown for the README ##
################################

### the same table as Markdown, with a last row for all loci: total sites and the sum of the gene-tree log-likelihoods
### (step 03's sum_logL.txt, the number step 04 compares with the concatenation log-likelihood)
sum_logL=$(cat results/03_gene_trees/sum_logL.txt)
awk -F'\t' -v sum_logL="$sum_logL" '
    NR == 1 {
        print "| Locus | Gene | Function | BLAST agreement | Sites | Best model (BIC) | Log-likelihood |"
        print "|---|---|---|---|---|---|---|"
        next
    }
    {
        printf "| %s | *%s* | %s | %s | %s | %s | %s |\n", $1, $2, $3, $4, $5, $6, $7
        total += $5
    }
    END { printf "| all loci | | | | %d | | %s (sum) |\n", total, sum_logL }
' "$OUT/locus_table.tsv" > "$OUT/locus_table.md"

##############################
##### inspect the output #####
##############################

### count the rows (should equal the number of loci) and show the table
echo "$rows_out loci"
column -t -s$'\t' "$OUT/locus_table.tsv"
