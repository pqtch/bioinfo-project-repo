# 07 — compare the trees: RF distance and the focal-taxa vote

**Spec:** step 8. **Script:** `scripts/07_compare.sh` (with `scripts/07_compare_trees.py`, which computes the RF distances and the vote; gotree's RF is kept as a second count in `rf_gotree.txt`). **Writes:** `results/07_compare/`.

**Reads:** the rooted trees from `results/06_plot/`, the gene trees from `results/03_gene_trees/`; `OUTGROUP`, `FOCAL_TAXA`.

**Method.**
1. **RF distance (class 25):** `gotree compare trees --rf -i <concat_rooted> -c <astral_rooted>`; normalized RF = RF / (2(n − 3)) for n taxa; write both to `rf.tsv`.
2. **The focal-taxa vote (the research question):** for the three taxa in `FOCAL_TAXA`, each tree (every gene tree, the concatenation tree, the ASTRAL tree), rooted on `OUTGROUP`, supports one of three arrangements: which two are each other's closest relatives. A pair is together when their common ancestor does not include the third. Write `focal_votes.tsv` (`tree`, `arrangement`, `support at that node`) and a tally line. Use Biopython (`Bio.Phylo`: `root_with_outgroup`, `common_ancestor`, `get_terminals`).

**Options to explain.** RF counts splits found in one tree and not the other; it treats every disagreement alike, a deep one or a shallow one. The vote is the same as ASTRAL's quartet idea applied to one node.

**Outputs.** `rf.tsv`, `focal_votes.tsv`.

**Caveats.** RF = 0 means the same topology, not the same support. Gene trees that disagree may be weakly supported: report each vote with its support, and count how many are well supported (UFBoot ≥ 95). The README's discussion covers the causes the spec lists: incomplete lineage sorting, gene tree estimation error, limited signal per locus, model choice.

**Check after the run.** The tally adds up to the number of gene trees; compare with the OrthoMaM reference tree (`docs/orthomam_tree.jpg`).
