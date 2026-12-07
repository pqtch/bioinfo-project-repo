# Step 08 — assemble the locus table

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


**Script:** [`scripts/08_locus_table.sh`](../../scripts/08_locus_table.sh) · **Writes:** `results/08_locus_table/` · **Spec steps:** 2–4 (the locus table)

**Tool.** awk, a small text-processing language that ships with every Linux system, joins the per-locus tables the earlier steps wrote: the gene (step 01), the alignment sites (step 02), and the best model and log-likelihood (step 03). It adds each gene's function from `docs/gene_functions.tsv`.

**Why this tool.** The spec builds one locus table across steps 2 to 4. Each step already writes its column to a file, so the table is a join, not a new analysis, and awk does it without installing anything. Building the table from those files, rather than typing it, keeps every number in it the one the pipeline produced.

**Gene functions.** No step produces a gene's function: BLAST names the gene, not what it does. `docs/gene_functions.tsv` is the one hand-written input (`gene`, `function`, `source`). Each function is summarized from the NCBI Gene record (Brown et al. 2015; see the [Bibliography](../../README.md#bibliography)) of the mouse gene that step 01's BLAST hits name, by its GeneID. Another group writes its own rows for its own genes; the script stops if a gene has none.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `awk -F'\t'` | reads tab-separated columns | all inputs are TSV |
| `-v OFS='\t'` | writes tab-separated columns | the TSV output |
| `-v name=value` | passes a shell value into awk | the input file names, and step 03's sum of log-likelihoods |
| `FNR == 1 { next }` | skips each file's header row | every input has one |

**Caveats.**
- A join drops a row silently when its key is missing from one table. The script instead stops and names the locus or gene, and it checks that the table has as many rows as step 01 found loci.
- The functions are summaries of database records, mostly predicted from sequence similarity (NCBI Gene says "predicted to" for Paqr5, Angel1, Map3k19 and Setx), and they describe the mouse gene, which is the BLAST reference.
- Locus 56 is *Cacna1f* in nine species but the opossum hit *Cacna1c*, a paralog (step 01). The table's BLAST agreement column (9/10) keeps that visible.
- `locus_table.md` is generated. The table in the Result below is pasted from it, so it falls behind if a step is re-run; after a re-run, paste the file in again.

**Command.**
The join, into `locus_table.tsv` (the input file names are set at the top of the script):
```bash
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
```
The Markdown copy, `locus_table.md`, with a last row for total sites and the sum of the gene-tree log-likelihoods:
```bash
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
```

**Result.** The table is [`results/08_locus_table/locus_table.md`](../../results/08_locus_table/locus_table.md) (and `locus_table.tsv`); the README shows it under [Results](../../README.md#results). Ten rows, one per locus, with no empty cells. The ten loci are ten different genes, with functions ranging from structural proteins of the extracellular matrix (*Col4a1*, *Fbn1*) to calcium channels (*Cacna1e*, *Cacna1f*), signalling (*Paqr5*, *Map3k19*), the synapse (*Csmd2*) and RNA processing (*Angel1*, *Setx*). The alignments run from 990 to 10,639 sites, 55,286 in all, and the sum of the ten gene-tree log-likelihoods is −239,249.49, the value step 04 compares with the concatenation. Every gene was identified by all ten species but *Cacna1f* (locus 56, 9/10; step 01).
