# Challenges

*The full list; the [README](../README.md#challenges) has its summary.*

Each challenge and how we resolved it, in pipeline order; the commit history (`git log`) holds the changes.

- **First scripts written in the class tutorials' style.** The first BLAST and MAFFT scripts (2026-12-03) followed the class tutorials, which had to be run one section at a time, with paths tied to one account on erdos. We rewrote every step as one script that runs top to bottom from any clone, reads `config.sh`, stops on an error, and writes its warnings and the numbers the README reports to files. The superseded results folder was removed.
- **Naming the loci.** A locus's top BLAST hit alone can mislead when paralogs score almost as well, so step 01 records every species' best hit. That showed the opossum's best hit in locus 56 is *Cacna1c*, a paralog, while the other nine species hit *Cacna1f*; the locus table keeps the 9/10.
- **Alignment strategy.** MAFFT's `--auto` aligned our loci with three different strategies, depending on their size. We now force L-INS-i on all ten, which made three alignments shorter (step 02).
- **Results out of step with the scripts.** Twice a run on erdos used an older version of a script:
  - the first re-run of step 03 did not write its warnings and per-sequence tables;
  - step 04's first run left the concatenation model column of `models_compared.tsv` empty, because its parser did not match IQ-TREE 3's partition file.

  We fixed the parser, pulled before each run, and re-ran steps 03 and 04.
- **Reproducibility of IQ-TREE.** With a fixed seed and 4 threads, re-runs still changed a few UFBoot values by 1. Each re-run gave the same topologies, models and log-likelihoods, so we document the variation (step 03) instead of chasing it.
- **A missing file on erdos.** Step 08 stopped because `results/03_gene_trees/best_models.tsv` was missing in the erdos clone. We re-ran step 03, then steps 05 to 07 on the new gene trees so that every results folder comes from the same trees; the results did not change (step 03).
- **Warnings that do not say "warning".** ASTRAL's main warning, that a branch's support rests on only ten genes, reads "You may want to ignore posterior probabilities…". Our first search for "warn" missed it, so `warnings.tsv` came out empty; the script now searches for that phrase too (step 05).
- **Readable figures.** The first concatenation figure was illegible. Bio.Phylo writes each support value in the middle of its branch, our script wrote a second copy beside each node, and the internal branches are too short at scale for any label to fit. We turned Bio.Phylo's copy off, drew both support figures as cladograms, and added a separate figure with the branch lengths to scale (step 06). gotree's own version command printed nothing on erdos, so the version is read from conda.
- **Reading unrooted trees as rooted.** IQ-TREE and ASTRAL write unrooted trees from an arbitrary taxon. Instead of rerooting each gene tree, step 07 reads each branch's clade as the side without the outgroup. A built-in self-test checks this on small trees with known answers, and it fails when the outgroup step is removed.
- **Interpreting the comparison.** RF = 0 suggested the two methods agree. The vote showed the gene trees split 4–4–2 on the treeshrew, and the alignment lengths showed why concatenation and ASTRAL still choose the same pair (step 07). We did not compare our trees with the OrthoMaM reference tree (Figure 1 of the spec): it is available to us only as a picture, and we chose not to draw conclusions from reading one.
