# Step 05 — a species tree under the multispecies coalescent with ASTRAL

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


**Script:** [`scripts/05_astral.sh`](../../scripts/05_astral.sh) · **Writes:** `results/05_astral/` · **Spec step:** 6

**Tool.** ASTRAL-III estimates a species tree from a set of unrooted gene trees (Zhang et al. 2018). It breaks every gene tree into quartets (the unrooted tree of each set of four taxa) and finds the species tree that agrees with the most gene-tree quartets. Under the multispecies coalescent the most common arrangement of each quartet is the species tree's, so ASTRAL stays consistent when incomplete lineage sorting makes gene trees disagree. Each branch gets a local posterior probability (LPP), computed from how often the gene trees show its arrangement rather than the two alternatives (Sayyari and Mirarab 2016; see the [Bibliography](../../README.md#bibliography)).

**Why this tool.** The spec names ASTRAL, and we used it in class (class 25). It needs only the gene trees from step 03, and its quartet counts speak to the research question: at the branch that joins two of the focal taxa it reports what share of the gene-tree quartets supports each of the three arrangements. Concatenation (step 04) pools the sites into one tree; ASTRAL lets each locus have its own history.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `-i` | the gene trees, one Newick tree per line | `results/05_astral/gene_trees.nwk`, the `.treefile`s of step 03 joined with `cat` |
| `-o` | the output species tree | `astral.nwk` |
| `-t` | what to write on each branch. By default the LPP (0–1); `-t 2` writes full annotations: `q1`, `q2`, `q3` (the share of quartets supporting the tree's arrangement and the two alternatives), `pp1`, `pp2`, `pp3` (their posterior probabilities) and `EN` (the effective number of gene trees) | default for `astral.nwk`, which step 06 plots; `-t 2` for `astral_annotated.nwk`, which shows the quartet support of the focal-taxa branch |
| `-q` | scores a given tree against the gene trees instead of searching: its quartet score, with ASTRAL branch lengths and LPP on its branches | the concatenation tree of step 04, so both trees are measured against the same gene trees |
| collapsing weak branches | gene-tree branches with low support (e.g. UFBoot < 10) can be collapsed into polytomies before ASTRAL, which reduces the effect of gene-tree error (Zhang et al. 2018); ASTRAL has no flag for it, it is done to the input trees | not used: the spec asks for the ML gene trees as they are |

The script records the ASTRAL version from its log in `results/05_astral/versions.txt`.

**Caveats.**
- Ten gene trees are little evidence: each is a tenth of it, so LPP values will be modest and one wrong gene tree can move a weak branch.
- ASTRAL takes the gene trees as correct and ignores their UFBoot support. A poorly supported gene tree (short treeshrew sequences, partial platypus and elephant; step 03) counts as much as a well-supported one. This gene tree estimation error is discussed in step 07.
- Branch lengths are in coalescent units (short means much discordance among gene trees), not substitutions per site as in the concatenation tree. Terminal branches have no length, because one sequence per species says nothing about them.
- The species tree is unrooted; ASTRAL writes it starting from an arbitrary taxon. Step 06 roots it on the outgroup.
- The script stops unless the species tree has exactly the taxa of the gene trees, and unless each log gives a normalized quartet score (the share of all gene-tree quartets that the tree agrees with). It writes both trees' scores to `quartet_scores.tsv` and ASTRAL's warnings to `warnings.tsv`. ASTRAL's main warning does not contain the word "warning": it reads "You may want to ignore posterior probabilities … of the following branch", followed on the next log line by the branch's taxa; the script counts these lines too.

**Command.**
```bash
cat results/03_gene_trees/*.treefile > "$OUT/gene_trees.nwk"
astral -i "$OUT/gene_trees.nwk" -o "$OUT/astral.nwk" 2> "$OUT/astral.log"
astral -i "$OUT/gene_trees.nwk" -o "$OUT/astral_annotated.nwk" -t 2 2> "$OUT/astral_annotated.log"
astral -q results/04_concat/concat.treefile -i "$OUT/gene_trees.nwk" -o "$OUT/concat_scored.nwk" 2> "$OUT/concat_scored.log"
```

**Result.** ASTRAL 5.7.8 read all ten gene trees, with every taxon in every tree, and the species tree (`results/05_astral/astral.nwk`) has all ten taxa. It agrees with 1,857 of the 2,100 quartets in the gene trees, a normalized quartet score of 0.884 (`quartet_scores.tsv`, `astral.log`).

**The ASTRAL tree has the same topology as the concatenation tree.** Scored against the same gene trees, the concatenation tree gets the same quartet score, 0.884, and the same LPP and length on every branch (`concat_scored.nwk`); step 07 confirms this with the RF distance. Both trees put the treeshrew with the orangutan, and the orangutan–treeshrew–mouse clade with them.

**The focal branch is the weakest in the tree.** The treeshrew–orangutan branch has LPP 0.42 and a length of 0.047 coalescent units. Its annotations (`astral_annotated.nwk`) show why: 40% of the quartets around it support treeshrew + orangutan (`q1 = 0.4`), but another 40% support one of the two alternatives (`q3 = 0.4`), and 20% support the third (`q2 = 0.2`). The two leading arrangements are tied, with equal posteriors (`pp1 = pp3 = 0.419`), so the gene trees do not decide between them. ASTRAL had to place one, and it placed treeshrew + orangutan, the arrangement the concatenation also found with only UFBoot 58. Step 07's vote of the individual gene trees shows which pair the other 40% support. The branch above it, which joins the three focal taxa, has LPP 1.00, and every quartet around it supports it (`q1 = 1.0`).

The other branches: the platypus–opossum branch (the two non-placentals), the branch that separates Boreoeutheria (primate, rodent, treeshrew, bat, dog, dolphin) from the rest, and the one that joins bat, dog and dolphin each have LPP 1.00. Two branches are uncertain. The armadillo's position, branching off before the elephant instead of joining it as Atlantogenata, has LPP 0.45 (`q1 = 0.4`, `q3 = 0.35`). Dog + dolphin, excluding the bat, has LPP 0.68.

ASTRAL warns on all seven internal branches that their support rests on an effective number of only ten genes and may be ignored (`warnings.tsv`). That is the "ten gene trees are little evidence" caveat, in ASTRAL's words.

In `concat_scored.nwk` the terminal branches keep IQ-TREE's lengths (substitutions per site) while the internal ones are ASTRAL's coalescent units, so that file is for its scores, not for plotting; step 06 plots `concat.treefile` and `astral.nwk`.

**Further references for this step.**
- Sayyari E, Mirarab S. 2016. Fast coalescent-based computation of local branch support from quartet frequencies. *Molecular Biology and Evolution* 33(7): 1654–1668. https://doi.org/10.1093/molbev/msw079
