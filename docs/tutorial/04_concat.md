# Step 04 — one partitioned concatenation tree with IQ-TREE

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


**Script:** [`scripts/04_concat.sh`](../../scripts/04_concat.sh) · **Writes:** `results/04_concat/` · **Spec step:** 5

**Tool.** IQ-TREE again (Minh et al. 2020; Wong et al. 2025), now on all ten alignments at once. In a partitioned analysis each locus keeps its own substitution model, but all loci share one tree topology (Chernomor et al. 2016). ModelFinder picks the model of each partition and UFBoot puts support values on the branches, as in step 03.

**Why this tool.** The spec asks for a partitioned concatenation with IQ-TREE's `-p` and a folder of alignments. The same program built the gene trees in step 03, so the two kinds of log-likelihood can be compared. Concatenation pools the signal of all loci into one tree; ASTRAL (step 05) is the alternative that lets the loci have different histories.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `-p` | partitions share one topology; each has its own model and its own evolutionary rate, so its branch lengths are the shared ones scaled up or down | the folder `results/04_concat/alignments/`, one partition per file |
| `-q` | partitions share one topology and identical branch lengths | not used: our loci evolve at different rates |
| `-Q` | each partition has its own branch lengths | not used: many more parameters, and the spec names `-p` |
| `-m MFP` | ModelFinder picks the best model for each partition by BIC | on, so each locus gets its best model as the spec asks |
| `-m MFP+MERGE` | also merges partitions whose models are similar | not used: the spec asks for the best model per locus |
| `-B 1000`, `-bnni` | ultrafast bootstrap with 1000 replicates, each bootstrap tree refined by NNI | as in step 03 |
| `-T`, `--seed` | CPU threads and random seed | `THREADS` and `SEED` from `config.sh` |
| `--prefix`, `-redo` | output names, and overwriting an earlier run | `results/04_concat/concat`, on |

**Caveats.**
- `-p` reads every file in the folder as a partition, so the script empties the folder and copies in only the alignments from step 02. The taxon names must be the same in every alignment.
- The sum of the gene-tree log-likelihoods (step 03) should be slightly higher (less negative) than the concatenation log-likelihood: the concatenation forces all loci onto one tree, while each gene tree is free to fit its own locus. If the sum is lower, the inputs differ from step 03's or a search failed, and the script warns.
- Concatenation assumes all loci share one history. Incomplete lineage sorting breaks that assumption, and concatenation can then give a wrong tree with high support. That is why we also build an ASTRAL tree (step 05).
- UFBoot on thousands of concatenated sites tends to give high support. That measures how consistent the sites are, not whether the loci agree; step 07 asks how many gene trees support each arrangement.
- The script writes the concatenation logL, the gene-tree sum and their difference to `results/04_concat/logL_comparison.tsv`, and IQ-TREE's warnings to `warnings.tsv`. It also writes each partition's model next to step 03's model for the same locus to `models_compared.tsv`. ModelFinder fits each partition on the shared tree rather than on its own gene tree, so a model can differ from step 03's. The script stops if it cannot read a partition's model from `concat.best_scheme.nex`. To force step 03's models instead, give IQ-TREE a NEXUS partition file that names each locus's model; we let ModelFinder choose, as the spec's example does.

**Command.**
```bash
rm -rf "$OUT/alignments"
mkdir -p "$OUT/alignments"
cp results/02_mafft/*_aligned.fasta "$OUT/alignments/"
"$IQTREE" -p "$OUT/alignments" -m MFP -B 1000 -bnni -T "$THREADS" --seed "$SEED" --prefix "$OUT/concat" -redo > /dev/null
```

**Result.** The concatenation tree has a log-likelihood of −239,906.28. The ten gene trees sum to −239,249.49, which is higher by 656.79 log-likelihood units (`results/04_concat/logL_comparison.tsv`). A re-run with the same seed and threads gave the same topology and support values, and a log-likelihood 0.01 higher. This is the expected sign and size: the two are close, and the sum is higher because each gene tree may fit its own locus. ModelFinder chose the same model as step 03 for six loci and a different one for four (`models_compared.tsv`):
- locus 55: GTR+F+I+G4 in step 03, GTR+F+I+R2 here
- locus 58: GTR+F+I+R2 in step 03, GTR+F+R3 here
- locus 59: GTR+I+G4 in step 03, SYM+I+G4 here
- locus 60: TIM3+F+I+R2 in step 03, TIM2+F+R3 here

All four are close variants. Loci 55 and 58 keep the GTR rate matrix and change only how rates vary across sites. Locus 59 keeps everything but the base frequencies (SYM is GTR with equal frequencies). Locus 60 swaps TIM3 for TIM2, which has as many parameters but ties a different pair of rates together, and changes its rate variation. The only warnings (`warnings.tsv`) are the three loci whose sequences are more than 50% gaps, as in step 03.

In the concatenation tree (`concat.treefile`) the treeshrew groups with the orangutan, with UFBoot 58, below the 95 threshold. The clade of treeshrew, orangutan and mouse has UFBoot 100. So the concatenation puts the three focal taxa together with confidence, but does not resolve which two are closest. Steps 05 and 07 ask whether the gene trees and ASTRAL agree.

**Further references for this step.**
- Chernomor O, von Haeseler A, Minh BQ. 2016. Terrace aware data structure for phylogenomic inference from supermatrices. *Systematic Biology* 65(6): 997–1008. https://doi.org/10.1093/sysbio/syw037
