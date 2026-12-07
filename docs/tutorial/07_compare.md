# Step 07 — compare the trees: Robinson–Foulds distance and the focal-taxa vote

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


**Script:** [`scripts/07_compare.sh`](../../scripts/07_compare.sh), which calls [`scripts/07_compare_trees.py`](../../scripts/07_compare_trees.py) · **Writes:** `results/07_compare/` · **Spec step:** 8

**Tool.** The Robinson–Foulds (RF) distance between two trees on the same taxa is the number of clades found in one tree and not in the other (Robinson and Foulds 1981; see the [Bibliography](../../README.md#bibliography)). Two trees with the same topology have RF 0. With *n* taxa a rooted, fully resolved tree has *n* − 3 clades besides the single taxa and the clade of all taxa but the outgroup, so the largest possible RF is 2(*n* − 3), 14 for our ten taxa; dividing by it gives the normalized RF, from 0 to 1. Our Python script (`scripts/07_compare_trees.py`, with Bio.Phylo) computes the RF distance, and gotree's `compare trees` computes it a second time. The same script then asks the research question of every tree: which two of the three focal taxa does it put together?

**Why this tool.** The spec suggests the RF distance, and we computed it with gotree in class (class 25). The RF distance alone does not answer our question: it counts disagreements anywhere in the tree, a deep one or a shallow one alike. The focal-taxa vote looks at one node only. With one primate, one rodent and one treeshrew there are three possible arrangements, (treeshrew, orangutan), (treeshrew, mouse) and (orangutan, mouse), and each gene tree votes for one. This is ASTRAL's quartet idea (step 05) applied to the one node we care about, with each vote's support kept.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `gotree compare trees -i`, `-c` | the reference tree and the tree compared with it | the rooted concatenation and ASTRAL trees from step 06 |
| `gotree compare trees --rf` | reports the RF distance | on; its output is kept in `rf_gotree.txt` as a second count |
| `--gene-trees`, `--concat`, `--astral` (our script) | the trees to compare | the ten gene trees of step 03, the rooted trees of step 06 |
| `--outgroup` (our script) | each tree is read as rooted on this taxon | `OUTGROUP` from `config.sh` (the platypus) |
| `--focal` (our script) | the three taxa of the vote | `FOCAL_TAXA` from `config.sh` (treeshrew, orangutan, mouse) |
| `--lengths` (our script) | a table of each locus's number of sites; adds them to the vote tables | step 02's `alignment_lengths.tsv`: concatenation weighs a locus by its sites, ASTRAL counts each gene tree once |
| `--self-test` (our script) | checks the logic on five-taxon trees with known answers and stops on a failure | run first by `07_compare.sh`, before the real trees |
| support threshold | a vote counts as well supported at UFBoot ≥ 95 (gene trees, concatenation) or LPP ≥ 0.95 (ASTRAL) | fixed in the script |

**How the script reads a tree.** IQ-TREE and ASTRAL write unrooted trees, starting from an arbitrary taxon. Each internal branch splits the taxa into two sides; the side without the outgroup is the clade that branch defines when the tree is rooted on the outgroup. So the script reads every tree, gene trees included, as rooted on the outgroup without rerooting it, and each clade keeps the support of its branch. Two of the three focal taxa are together when their smallest common clade does not hold the third. If the three meet at one node (a polytomy), the tree votes for no pair.

**Caveats.**
- RF = 0 means the same topology, not the same support. `clades_compared.tsv` lists every clade of either tree with its support in each, so a shared but weak clade shows.
- RF treats every disagreement alike: one taxon moved far away can change several clades, one swap of neighbours changes two.
- A vote is only as good as its gene tree. Gene trees with low support at the focal node may be wrong (gene tree estimation error); the tally counts how many votes are well supported. The discordance it shows has several possible causes the spec asks us to weigh: incomplete lineage sorting, gene tree estimation error (short treeshrew sequences; step 03), limited signal in each locus, and model choice.
- The script stops unless every tree has the same taxa, with the focal taxa among them, and unless the tally adds up to the number of gene trees.

**Command.**
```bash
python3 scripts/07_compare_trees.py --self-test
python3 scripts/07_compare_trees.py --gene-trees results/03_gene_trees --concat results/06_plot/concat_rooted.nwk --astral results/06_plot/astral_rooted.nwk --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --out "$OUT" --lengths results/02_mafft/alignment_lengths.tsv
gotree compare trees --rf -i results/06_plot/concat_rooted.nwk -c results/06_plot/astral_rooted.nwk > "$OUT/rf_gotree.txt"
```

**Outputs.** `rf.tsv` (RF, its maximum and the normalized RF), `rf_gotree.txt` (gotree's count), `clades_compared.tsv` (every clade of either tree, with its support in each), `gene_tree_rf.tsv` (each gene tree's RF to both trees), `focal_votes.tsv` (every tree's arrangement, support and, for a gene tree, its sites), `focal_tally.tsv` (the gene trees' votes per arrangement, how many are well supported, and the sites and share of all sites in those loci).

**Result.** The self-test passed, and the script compared ten gene trees, the concatenation tree and the ASTRAL tree, all with the same ten taxa.

**The concatenation and ASTRAL trees have the same topology: RF = 0 of a possible 14** (normalized RF 0; `rf.tsv`, and gotree's count in `rf_gotree.txt` is also 0). All seven clades are in both (`clades_compared.tsv`). Four are well supported in both (UFBoot 100, LPP 1.00): bat + dog + dolphin; mouse + orangutan + treeshrew; Boreoeutheria; and the placentals. Three are weak in both: dog + dolphin (52, 0.68), the armadillo branching off before the elephant (72, 0.45), and treeshrew + orangutan (58, 0.42).

**The gene trees do not agree on the treeshrew** (`focal_votes.tsv`, `focal_tally.tsv`):

| Arrangement | Gene trees (loci) | Well supported | Sites in those loci |
|---|---|---|---|
| treeshrew + orangutan | 4 (55, 56, 59, 60) | 0 | 30,223 (55%) |
| treeshrew + mouse | 4 (51, 52, 53, 54) | 0 | 9,994 (18%) |
| orangutan + mouse | 2 (57, 58) | 0 | 15,069 (27%) |

No vote reaches UFBoot 95; the strongest are 93 (loci 56 and 59, treeshrew + orangutan) and 86 (locus 53, treeshrew + mouse). These counts match ASTRAL's quartet annotations at the focal branch in step 05 (`q1 = 0.4`, `q3 = 0.4`, `q2 = 0.2`), so the 40% that did not support treeshrew + orangutan supported treeshrew + mouse. Three gene trees (loci 55, 56, 59) have exactly the species tree's topology. The rest differ by RF 4 to 6, and locus 53 by 12 of 14 (`gene_tree_rf.tsv`).

**So the two methods agree, but not because the data decide the focal node.** The two leading arrangements are tied in gene trees, four against four:
- **ASTRAL** counts each gene tree once, so its quartet scores for the two are equal. Its choice of treeshrew + orangutan is not decided by these data, and its LPP of 0.42 says as much.
- **Concatenation** weighs each locus by its sites. The four treeshrew + orangutan loci are long (5,013 to 10,639 sites) and hold 55% of all sites. The four treeshrew + mouse loci are the four shortest (990 to 3,987 sites) and hold 18%. The pooled sites lean to treeshrew + orangutan, but only to UFBoot 58.

The tree's other uncertain clades are also weak in both trees, so the agreement on them is not strong evidence either.

**Why the gene trees disagree.** The spec asks us to weigh four causes:
- **Incomplete lineage sorting (ILS).** ASTRAL estimates the focal branch at 0.047 coalescent units (`astral.nwk`), a very short time between the two splits. Under the multispecies coalescent, a gene tree matches the species tree for three taxa with probability 1 − ⅔e^(−t). That is 0.36 at t = 0.047, with 0.32 for each of the two alternatives: close to a three-way tie, as observed (4, 4 and 2 of 10). This is consistency, not proof: ASTRAL estimated t from these same gene trees.
- **Gene tree estimation error.** No gene tree supports its focal arrangement at UFBoot ≥ 95, so each vote could be wrong without any ILS. The treeshrew sequences are shorter than the mouse's and orangutan's in every locus. The treeshrew fails IQ-TREE's composition test in loci 54, 55, 56 and 60 (step 03), but those loci vote both ways (54 for treeshrew + mouse, the other three for treeshrew + orangutan), so composition bias shows no single direction. Locus 53, 12 of 14 clades away from the species tree, has a partial platypus (70% gaps), and its tree joins the elephant with the opossum: a deep error, not one at the focal node only.
- **Limited signal per locus.** The treeshrew + mouse loci are the four shortest, and their support is 33 to 86. A locus of 1,000 to 4,000 sites carries few changes on a branch this short.
- **Model choice.** Concatenation chose a different model than the gene tree did for four loci (55, 58, 59, 60; step 04). We did not test whether forcing one set of models would change the focal node; with UFBoot 58 it could.

**Answer to the research question.** Both methods place the treeshrew within Euarchontoglires with the orangutan and the mouse, with full support. Within that clade, our ten loci do not decide its position. Two arrangements are tied in gene trees. Concatenation favours treeshrew + orangutan because those loci are longer, and ASTRAL breaks the tie the same way without support. Deciding it would take many more loci, so that ILS and gene-tree error average out, and well-supported gene trees, which longer or more complete treeshrew sequences would help.

**Further references for this step.**
- Robinson DF, Foulds LR. 1981. Comparison of phylogenetic trees. *Mathematical Biosciences* 53(1–2): 131–147. https://doi.org/10.1016/0025-5564(81)90043-2
