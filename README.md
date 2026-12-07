# bioinfo-project-repo

A reproducible phylogenomics pipeline for ten OrthoMaM loci from ten mammals (CISC 4020, Fordham, Fall 2026, group 6: Patch Shields, Sam Watson, Theda Wilkens). Each step is one script in [`scripts/`](scripts/), run in numbered order, and writes to its own folder in `results/`. Another group can run it on its own loci by replacing `data/raw/` and editing [`config.sh`](config.sh), and can reuse our Claude Code setup to build its own pipeline: see [Using this setup](#using-this-setup).

This README is the tutorial in brief. Each step links to its **full step** page in [`docs/tutorial/`](docs/tutorial/), with every option, caveat and command.

## About

**Research goal.** Where does the treeshrew (*Tupaia belangeri*) belong: closest to the primates (the orangutan, *Pongo abelii*), closest to the rodents (the mouse, *Mus musculus*), or neither? And do a concatenated maximum likelihood (ML) tree and a coalescent species tree from ASTRAL give the same answer? With one primate, one rodent and one treeshrew there are three possible arrangements, so every tree, including every gene tree, can be asked which one it supports.

**Why this approach.** The spec fixes the pipeline: BLAST → MAFFT → IQ-TREE gene trees → partitioned concatenation → ASTRAL → rooted plots → comparison. The two species-tree methods weigh the data differently. **Concatenation** pools all 55,286 sites into one tree, so long loci count more, and assumes every locus shares one history. **ASTRAL** gives each gene tree one vote and allows genes to disagree, as incomplete lineage sorting makes them do. Comparing them, and the gene trees' own votes, tells "the methods agree because the data are clear" apart from "they agree although the data are not".

**Alternatives.** BLAST against all of NCBI nt instead of one genome's coding sequences; a codon-aware aligner (MACSE); RAxML-NG or codon models for the gene trees; merged partitions (`-m MFP+MERGE`) for the concatenation; collapsing weak gene-tree branches before ASTRAL, SVDquartets, or a Bayesian coalescent method (StarBEAST) for the species tree; FigTree or ggtree for plotting.

**Tested and rejected.** MAFFT's `--auto` (it aligned our loci with three different strategies, so we force L-INS-i; step 02). IQ-TREE's `-T AUTO` (the seed reproduces a run only with a fixed thread count; step 03). Support labels on a to-scale tree (illegible; step 06).

The full About, with the reason for each alternative: [docs/about.md](docs/about.md).

## Quick start

On erdos (the class server):

```console
git clone https://github.com/pqtch/bioinfo-project-repo.git
cd bioinfo-project-repo
conda create -n bioinformatics -c conda-forge -c bioconda blast ncbi-datasets-cli unzip mafft
conda activate bioinformatics
bash scripts/01_blast.sh    # then 02, 03 … 08, in order
```

Steps 03 onward add their own tools; each script's header lists its `conda install` line, and each writes the versions it used to `results/NN_<step>/versions.txt`. Setup details and caveats: [docs/tutorial/setup.md](docs/tutorial/setup.md).

## The data

Ten files, `data/raw/locus_51.fasta` to `locus_60.fasta`, copied unchanged from `project_repository/group_6/` in the course repository. They come from OrthoMaM, a database of curated single-copy orthologous coding sequences of mammals (Ranwez et al. 2007; Allio et al. 2024). Each is FASTA: a header naming the species (`>Mus_musculus`), then its sequence. Every file has the same ten species, as **unaligned coding DNA**. Known problems: the treeshrew is shorter than mouse and orangutan in every locus, the platypus is partial in loci 53, 54 and 57, and the elephant in 57. → [full step](docs/tutorial/data.md)

## Step-by-step

### Step 01 — identify the loci with BLAST
**Tool:** `blastn` (BLAST+; Camacho et al. 2009) against a local database of the mouse genome's coding sequences, downloaded with NCBI Datasets (O'Leary et al. 2024). **Key options:** `-task blastn` (sensitive, for cross-species hits), `-evalue 1e-10`, tabular `-outfmt 6`. **Caveat:** one reference names each locus by its mouse ortholog; a close paralog can score almost as well, so every species' best hit is kept.
```bash
blastn -task blastn -query "$file" -db "$DB" -evalue 1e-10 -max_target_seqs 5 -num_threads "$THREADS" -outfmt "6 qseqid sseqid pident length evalue bitscore stitle" > "$OUT/${locus}_blast.tsv"
```
**Result:** ten genes, each locus named by all ten species except locus 56 (*Cacna1f*, 9/10; the opossum hits the paralog *Cacna1c*). → [full step](docs/tutorial/01_blast.md)

### Step 02 — align each locus with MAFFT
**Tool:** MAFFT (Katoh & Standley 2013). **Key options:** `--localpair --maxiterate 1000` (L-INS-i, its most accurate strategy) on every locus. **Caveat:** it aligns coding DNA as plain nucleotides, so gaps can break the reading frame.
```bash
mafft --localpair --maxiterate 1000 --thread "$THREADS" "$file" > "$OUT/${locus}_aligned.fasta" 2> "$OUT/${locus}_mafft.log"
```
**Result:** ten alignments of 990 to 10,639 sites (55,286 in all), all aligned with L-INS-i. → [full step](docs/tutorial/02_mafft.md)

### Step 03 — one ML gene tree per locus with IQ-TREE
**Tool:** IQ-TREE 3 (Minh et al. 2020; Wong et al. 2025) with ModelFinder (Kalyaanamoorthy et al. 2017) and ultrafast bootstrap (Hoang et al. 2018). **Key options:** `-m MFP` (best model by BIC), `-B 1000 -bnni` (UFBoot), `--seed` (reproducible). **Caveat:** UFBoot means "well supported" at ≥ 95, not 70; ten-taxon trees from short or partial sequences can be wrong.
```bash
"$IQTREE" -s "$file" -m MFP -B 1000 -bnni -T "$THREADS" --seed "$SEED" --prefix "$OUT/${locus}" -redo > /dev/null
```
**Result:** nine different best models across the ten loci; the gene-tree log-likelihoods sum to −239,249.49. → [full step](docs/tutorial/03_gene_trees.md)

### Step 04 — one partitioned concatenation tree with IQ-TREE
**Tool:** IQ-TREE on all ten alignments at once, one partition per locus. **Key options:** `-p` (shared topology, each locus its own model and rate), `-m MFP`, `-B 1000 -bnni`. **Caveat:** concatenation assumes one history for all loci and can be wrong with high support under incomplete lineage sorting.
```bash
mkdir -p "$OUT/alignments"
```
**Result:** log-likelihood −239,906.28, 656.79 below the gene-tree sum, the expected direction. Treeshrew + orangutan, UFBoot 58 (not supported). → [full step](docs/tutorial/04_concat.md)

### Step 05 — a species tree with ASTRAL
**Tool:** ASTRAL-III (Zhang et al. 2018), which finds the species tree that agrees with the most gene-tree quartets. **Key options:** `-i` gene trees, `-t 2` full quartet annotations, `-q` to score the concatenation tree. **Caveat:** ten gene trees are little evidence, and ASTRAL ignores their support.
```bash
astral -i "$OUT/gene_trees.nwk" -o "$OUT/astral.nwk" 2> "$OUT/astral.log"
```
**Result:** quartet score 0.884; the same topology as the concatenation tree. The treeshrew + orangutan branch is the weakest: LPP 0.42, with quartets split 40 / 40 / 20. → [full step](docs/tutorial/05_astral.md)

### Step 06 — root both trees on the platypus and plot them
**Tool:** `gotree reroot outgroup` (Lemoine & Gascuel 2021), then Biopython's Bio.Phylo (Cock et al. 2009) with matplotlib (Hunter 2007). **Key options:** UFBoot labels on the concatenation tree, LPP on the ASTRAL tree; both drawn as cladograms. **Caveat:** rooting changes how a tree reads, not its topology or support.
```bash
gotree reroot outgroup -i results/04_concat/concat.treefile "$OUTGROUP" > "$OUT/concat_rooted.nwk"
```
**Result:** the two figures under [Results](#results). → [full step](docs/tutorial/06_plot.md)

### Step 07 — compare the trees: RF distance and the treeshrew vote
**Tool:** our script `scripts/07_compare_trees.py` (Bio.Phylo) computes the Robinson–Foulds distance and asks every tree which two focal taxa it groups; gotree recounts the RF. **Key options:** `--focal` (the three taxa), `--lengths` (adds each locus's sites to the vote). **Caveat:** RF = 0 means the same topology, not the same support.
```bash
python3 scripts/07_compare_trees.py --gene-trees results/03_gene_trees --concat results/06_plot/concat_rooted.nwk --astral results/06_plot/astral_rooted.nwk --outgroup "$OUTGROUP" --focal $FOCAL_TAXA --out "$OUT" --lengths results/02_mafft/alignment_lengths.tsv
```
**Result:** RF = 0 of 14; the gene trees split 4 / 4 / 2 (table under [Results](#results)). → [full step](docs/tutorial/07_compare.md)

### Step 08 — assemble the locus table
**Tool:** `awk` joins the per-locus tables of steps 01–03 with the gene functions in `docs/gene_functions.tsv` (from NCBI Gene; Brown et al. 2015). **Caveat:** a join silently drops rows with a missing key, so the script stops instead.
```console
bash scripts/08_locus_table.sh
```
**Result:** the locus table under [Results](#results). → [full step](docs/tutorial/08_locus_table.md)

## Results

**Locus table** (generated by step 08, `results/08_locus_table/locus_table.md`; pasted here, so paste it again after a re-run):

| Locus | Gene | Function | BLAST agreement | Sites | Best model (BIC) | Log-likelihood |
|---|---|---|---|---|---|---|
| locus_51 | *Paqr5* | membrane progestin receptor gamma, a member of the progestin and adipoQ receptor family; predicted signaling receptor in the plasma membrane | 10/10 | 990 | HKY+F+G4 | -4718.298 |
| locus_52 | *Angel1* | angel homolog 1; predicted to bind mRNA 3' UTRs and the translation initiation factor eIF4E, with roles in mRNA processing and decay | 10/10 | 1998 | HKY+F+G4 | -8346.394 |
| locus_53 | *Snx19* | sorting nexin 19; binds phosphatidylinositol 3-phosphate on early endosome membranes; involved in dense core granule maturation and insulin secretion | 10/10 | 3019 | TPM3u+F+G4 | -15149.303 |
| locus_54 | *Map3k19* | mitogen-activated protein kinase kinase kinase 19; predicted protein kinase in signal transduction | 10/10 | 3987 | GTR+F+G4 | -19817.690 |
| locus_55 | *Col4a1* | alpha-1 chain of type IV collagen, an essential component of basement membranes | 10/10 | 5013 | GTR+F+I+G4 | -26180.263 |
| locus_56 | *Cacna1f* | alpha-1F subunit of an L-type voltage-gated calcium channel; needed for retinal development and vision (human mutations cause congenital stationary night blindness) | 9/10 | 5946 | TVM+F+G4 | -23694.724 |
| locus_57 | *Setx* | senataxin, a predicted DNA/RNA helicase involved in terminating RNA polymerase II transcription (human mutations cause ALS type 4 and an ataxia) | 10/10 | 8121 | TVM+F+I+G4 | -36763.347 |
| locus_58 | *Cacna1e* | alpha-1E subunit of the R-type voltage-gated calcium channel, which lets calcium into excitable cells such as neurons | 10/10 | 6948 | GTR+F+I+R2 | -25514.737 |
| locus_59 | *Fbn1* | fibrillin-1, an extracellular-matrix glycoprotein of calcium-binding microfibrils; its precursor also yields the hormone asprosin | 10/10 | 8625 | GTR+I+G4 | -35258.187 |
| locus_60 | *Csmd2* | CUB and Sushi multiple domains 2; involved in assembling and maintaining the postsynaptic density at glutamatergic synapses | 10/10 | 10639 | TIM3+F+I+R2 | -43806.546 |
| all loci | | | | 55286 | | -239249.4890 (sum) |

**The two trees** (step 06): same topology, three weak branches in both.

| Concatenation ML tree (UFBoot) | ASTRAL species tree (LPP) |
|---|---|
| ![concatenation tree](results/06_plot/concat_tree.png) | ![ASTRAL tree](results/06_plot/astral_tree.png) |

**The treeshrew vote** (step 07, `results/07_compare/focal_tally.tsv`):

| Arrangement | Gene trees (loci) | Well supported (UFBoot ≥ 95) | Share of sites |
|---|---|---|---|
| treeshrew + orangutan | 4 (55, 56, 59, 60) | 0 | 55% |
| treeshrew + mouse | 4 (51, 52, 53, 54) | 0 | 18% |
| orangutan + mouse | 2 (57, 58) | 0 | 27% |

**Answer.** Both methods put the treeshrew, orangutan and mouse together with full support, and give the same tree (RF = 0). But they agree without the data deciding the focal node: the gene trees tie four to four, no vote is well supported, concatenation leans to treeshrew + orangutan only because those four loci are the longest, and ASTRAL breaks the tie the same way at LPP 0.42. The causes the spec asks about (incomplete lineage sorting on a very short branch, gene-tree estimation error, little signal per locus, model choice) are weighed in [step 07](docs/tutorial/07_compare.md). Deciding the treeshrew's place would take many more loci.

## Challenges

- **MAFFT `--auto`** used three strategies across our loci; we force L-INS-i.
- **Results out of step with scripts:** two erdos runs used an older script; we pulled before every run and re-ran steps 03–07.
- **IQ-TREE reproducibility:** with a fixed seed, re-runs still moved a few UFBoot values by 1; topologies, models and likelihoods held, so we documented it.
- **Hidden warnings:** ASTRAL's main warning never says "warning"; the script now searches for its wording.
- **Illegible figures:** support labels collided on a to-scale tree; we drew cladograms plus a separate branch-length figure.
- **Reading unrooted trees:** step 07 reads each branch as a clade without the outgroup, checked by a built-in self-test.

Full details: [docs/challenges.md](docs/challenges.md).

## Bibliography

- Allio R, Delsuc F, Belkhir K, Douzery EJP, Ranwez V, Scornavacca C. 2024. OrthoMaM v12: a database of curated single-copy ortholog alignments and trees to study mammalian evolutionary genomics. *Nucleic Acids Research* 52(D1): D529–D535. https://doi.org/10.1093/nar/gkad834
- Brown GR, Hem V, Katz KS, Ovetsky M, Wallin C, Ermolaeva O, Tolstoy I, Tatusova T, Pruitt KD, Maglott DR, Murphy TD. 2015. Gene: a gene-centered information resource at NCBI. *Nucleic Acids Research* 43(D1): D36–D42. https://doi.org/10.1093/nar/gku1055
- Camacho C, Coulouris G, Avagyan V, Ma N, Papadopoulos J, Bealer K, Madden TL. 2009. BLAST+: architecture and applications. *BMC Bioinformatics* 10: 421. https://doi.org/10.1186/1471-2105-10-421
- Cock PJA, Antao T, Chang JT, Chapman BA, Cox CJ, Dalke A, Friedberg I, Hamelryck T, Kauff F, Wilczynski B, de Hoon MJL. 2009. Biopython: freely available Python tools for computational molecular biology and bioinformatics. *Bioinformatics* 25(11): 1422–1423. https://doi.org/10.1093/bioinformatics/btp163
- Hoang DT, Chernomor O, von Haeseler A, Minh BQ, Vinh LS. 2018. UFBoot2: improving the ultrafast bootstrap approximation. *Molecular Biology and Evolution* 35(2): 518–522. https://doi.org/10.1093/molbev/msx281
- Hunter JD. 2007. Matplotlib: a 2D graphics environment. *Computing in Science & Engineering* 9(3): 90–95. https://doi.org/10.1109/MCSE.2007.55
- Kalyaanamoorthy S, Minh BQ, Wong TKF, von Haeseler A, Jermiin LS. 2017. ModelFinder: fast model selection for accurate phylogenetic estimates. *Nature Methods* 14(6): 587–589. https://doi.org/10.1038/nmeth.4285
- Katoh K, Standley DM. 2013. MAFFT multiple sequence alignment software version 7: improvements in performance and usability. *Molecular Biology and Evolution* 30(4): 772–780. https://doi.org/10.1093/molbev/mst010
- Lemoine F, Gascuel O. 2021. Gotree/Goalign: toolkit and Go API to facilitate the development of phylogenetic workflows. *NAR Genomics and Bioinformatics* 3(3): lqab075. https://doi.org/10.1093/nargab/lqab075
- Minh BQ, Schmidt HA, Chernomor O, Schrempf D, Woodhams MD, von Haeseler A, Lanfear R. 2020. IQ-TREE 2: new models and efficient methods for phylogenetic inference in the genomic era. *Molecular Biology and Evolution* 37(5): 1530–1534. https://doi.org/10.1093/molbev/msaa015
- O'Leary NA, Cox E, Holmes JB, et al. 2024. Exploring and retrieving sequence and metadata for species across the tree of life with NCBI Datasets. *Scientific Data* 11: 732. https://doi.org/10.1038/s41597-024-03571-y
- Ranwez V, Delsuc F, Ranwez S, Belkhir K, Tilak MK, Douzery EJP. 2007. OrthoMaM: a database of orthologous genomic markers for placental mammal phylogenetics. *BMC Evolutionary Biology* 7: 241. https://doi.org/10.1186/1471-2148-7-241
- Wong TKF, Ly-Trong N, Ren H, Baños H, Roger AJ, Susko E, Bielow C, De Maio N, Goldman N, Hahn MW, Huttley G, Lanfear R, Minh BQ. 2025. IQ-TREE 3: phylogenomic inference software using complex evolutionary models. Preprint, *EcoEvoRxiv*. https://doi.org/10.32942/X2P62N
- Zhang C, Rabiee M, Sayyari E, Mirarab S. 2018. ASTRAL-III: polynomial time species tree reconstruction from partially resolved gene trees. *BMC Bioinformatics* 19(Suppl 6): 153. https://doi.org/10.1186/s12859-018-2129-y

Method papers cited only in a full step page are listed there.

## Using this setup

The repo is set up for Claude Code, an AI coding agent: a `CLAUDE.md` with a routing table, rules, a skill for writing each step, guards that stop the agent from running the pipeline or pushing, an automatic AI-use log, and git checks. To use it for your own project, copy `CLAUDE.md`, `.claude/` and `.githooks/` into your repo and run `git config core.hooksPath .githooks`. How each piece works, and how we used it: [docs/claude-code.md](docs/claude-code.md).

## Use of AI tools

**Tool:** Claude Code (Anthropic's coding agent, model Claude Opus 5.5), in this repository. **Tasks:** it wrote and revised the scripts and the tutorial, and committed its changes. It also read each gene's NCBI Gene record through NCBI's public E-utilities web interface to write the gene functions (step 08). It did not run the pipeline or push: guards in `.claude/hooks/` block the pipeline tools, the pipeline scripts and `git push` for the agent, and a group member ran every step on erdos. **Record:** [`docs/ai-use-log.md`](docs/ai-use-log.md) is written automatically (every prompt, file change, command and blocked call), and every agent commit names its session in `git log`. **How we checked it:** every number here is read from a results file a script wrote; a commit check keeps the tutorial's commands identical to the scripts; step 07 has a self-test; we read every output and figure, and had unsupported claims removed. Our rule is that every group member must be able to explain every command in the part they present, without the AI.

The full account, with the sessions, the guards' blocks and what the record does not cover: [docs/ai-use.md](docs/ai-use.md).
