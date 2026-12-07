# Step 01 — identify the loci with BLAST

*The full tutorial for this part; the [README](../../README.md) has its summary. Paths are from the repository root.*


**Script:** [`scripts/01_blast.sh`](../../scripts/01_blast.sh) · **Writes:** `results/01_blast/` · **Spec step:** 2

**Tool.** BLAST (Basic Local Alignment Search Tool) finds stretches of a query sequence that match sequences in a database, and scores each match by its identity, length and e-value (the number of matches that good expected by chance). `blastn` compares DNA with DNA. `makeblastdb` turns a FASTA file into a database that BLAST can search, and the NCBI Datasets command-line tool downloads the reference sequences (Camacho et al. 2009; O'Leary et al. 2024; see the [Bibliography](../../README.md#bibliography)).

**Why this tool.** The spec names BLAST. We search a local database of one well-annotated genome's coding sequences (mouse, GRCm39, `BLAST_REF_ACCESSION` in `config.sh`) instead of the whole NCBI nucleotide database. Every reference sequence's header names its gene (`[gene=Paqr5]`), so the gene can be read straight from the hit, and the search runs on erdos without sending queries to NCBI.

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `datasets download genome accession … --include cds` | downloads one genome assembly; `--include cds` fetches only its coding sequences | the accession in `config.sh` |
| `makeblastdb -dbtype nucl` | builds a nucleotide (not protein) database | `nucl`: our loci are DNA |
| `makeblastdb -parse_seqids` | keeps each sequence's ID so hits report it | on |
| `blastn -task` | search mode: `megablast` (default; fast, for near-identical sequences), `dc-megablast`, or `blastn` (short words, sensitive) | `blastn`, because most species differ from mouse by 10–30% |
| `-evalue` | drops hits more likely than this to occur by chance | `1e-10` |
| `-max_target_seqs` | the most database sequences kept per query | `5`; we use only the best |
| `-outfmt "6 …"` | tabular output, one row per hit, with the columns named | `qseqid sseqid pident length evalue bitscore stitle` |
| `-num_threads` | CPU threads | `THREADS` from `config.sh` |

**Caveats.**
- A single reference names each locus by its **mouse ortholog**. Close paralogs (for example `Cacna1e` and `Cacna1f`) can score almost as well, so the script reports every species' best hit and how many species agree on the gene, not only the name. In our data the opossum's best hit in locus 56 is *Cacna1c*, a related calcium-channel gene, while the other nine species hit *Cacna1f*.
- `-max_target_seqs` is not a "best N" filter: BLAST applies it during the search, so it can drop a better hit (Shah et al. 2019). We keep five and read the first row (the best e-value), which is enough to name the gene.
- BLAST names the gene, not its function. Each gene's function in the locus table comes from NCBI Gene, cited in `docs/gene_functions.tsv` (step 08).
- A hit can cover only part of a sequence: BLAST reports separate matching stretches (HSPs), and the first row is the best one. So `pident` and `length` describe that stretch, not the whole sequence (in locus 54 the orangutan's best hit covers 761 of its 3,645 bases).
- The mouse sequence in a locus need not match its own reference exactly. OrthoMaM's mouse *Map3k19* (locus 54) matches the GRCm39 coding sequence at 93.9%, so it is probably a different gene model or isoform; we have not checked which. This does not change the gene's name.
- The database (several hundred MB) is built once, in `BLAST_DB_DIR` outside the repository. The script skips the download and the build when they already exist.

**Command.**
```bash
datasets download genome accession "$BLAST_REF_ACCESSION" --include cds --filename "$REF_DIR/cds.zip"
unzip -o "$REF_DIR/cds.zip" -d "$REF_DIR"
makeblastdb -in "$CDS" -dbtype nucl -parse_seqids -out "$DB"
blastn -task blastn -query "$file" -db "$DB" -evalue 1e-10 -max_target_seqs 5 -num_threads "$THREADS" -outfmt "6 qseqid sseqid pident length evalue bitscore stitle" > "$OUT/${locus}_blast.tsv"
```
The script then writes two tables. `results/01_blast/species_best_hits.tsv` has one row per locus and species: the gene of that species' best hit, with its `pident`, `length`, `evalue` and `bitscore` (gene `none` if the species has no hit). `results/01_blast/gene_identifications.tsv` gives each locus the gene most of its species hit best: `locus`, `gene`, `species_agreeing` (e.g. `10/10`) and `other_genes` (each species that disagrees, as `species:gene`, or `-`).

**Result.** Every locus was identified with e-values of 0 or below 1e-100, and in nine of the ten loci all ten species hit the same mouse gene. In locus 56 nine species hit *Cacna1f* and the opossum hit *Cacna1c* (see Caveats), so the locus is *Cacna1f*. The gene of each locus is in `results/01_blast/gene_identifications.tsv`, and each species' best hit is in `results/01_blast/species_best_hits.tsv`. The genes agree with an earlier run of the same search made with the first version of this script. Each gene's function, for the locus table, comes from NCBI Gene (step 08).

**Further references for this step.**
- Shah N, Nute MG, Warnow T, Pop M. 2019. Misunderstood parameter of NCBI BLAST impacts the correctness of bioinformatics workflows. *Bioinformatics* 35(9): 1613–1614. https://doi.org/10.1093/bioinformatics/bty833
