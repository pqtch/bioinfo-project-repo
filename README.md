# bioinfo-project-repo

A reproducible phylogenomics pipeline for ten OrthoMaM loci from ten mammals (CISC 4020, Fordham, Fall 2026, group 6). Each step is one script in [`scripts/`](scripts/), run in numbered order; each writes to its own folder in `results/`. Settings a group changes (data folder, outgroup, focal taxa, BLAST reference, threads) are in [`config.sh`](config.sh).

## About

*To be written: research goal, why this approach, alternatives.*

## Step-by-step

All steps run on erdos, inside the class conda environment:

```console
git clone <this repository>
cd bioinfo-project-repo
conda activate bioinformatics
```

### Step 01 — identify the loci with BLAST

**Script:** [`scripts/01_blast.sh`](scripts/01_blast.sh) · **Writes:** `results/01_blast/` · **Spec step:** 2

**Tool.** BLAST (Basic Local Alignment Search Tool) finds stretches of a query sequence that match sequences in a database, and scores each match by its identity, length and e-value (the number of matches that good expected by chance). `blastn` compares DNA with DNA. `makeblastdb` turns a FASTA file into a database that BLAST can search, and the NCBI Datasets command-line tool downloads the reference sequences (Camacho et al. 2009; O'Leary et al. 2024; see Bibliography).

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
- A single reference names each locus by its **mouse ortholog**. Close paralogs (for example `Cacna1e` and `Cacna1f`) can score almost as well, so the table reports the best hit's identity and e-value, and how many species agree on the gene, not only the name.
- `-max_target_seqs` is not a "best N" filter: BLAST applies it during the search, so it can drop a better hit (Shah et al. 2019). We keep five and read the first row (the best e-value), which is enough to name the gene.
- BLAST names the gene, not its function. Each gene's function in the locus table comes from NCBI Gene or UniProt, cited there.
- The mouse sequence in each locus finds itself at about 100% identity. That is expected and does not affect the other species.
- The database (several hundred MB) is built once, in `BLAST_DB_DIR` outside the repository. The script skips the download and the build when they already exist.

**Command.**
```bash
datasets download genome accession "$BLAST_REF_ACCESSION" --include cds --filename "$REF_DIR/cds.zip"
unzip -o "$REF_DIR/cds.zip" -d "$REF_DIR"
makeblastdb -in "$CDS" -dbtype nucl -parse_seqids -out "$DB"
blastn -task blastn -query "$file" -db "$DB" -evalue 1e-10 -max_target_seqs 5 -num_threads "$THREADS" -outfmt "6 qseqid sseqid pident length evalue bitscore stitle" > "$OUT/${locus}_blast.tsv"
```
The script then gives each locus the gene that most of its species hit best, and writes it to `results/01_blast/gene_identifications.tsv` (`locus`, `gene`, `top_hit_pident`, `top_hit_evalue`, `species_agreeing`).

**Result.** *To be written after the run on erdos:* the gene of each locus, from `results/01_blast/gene_identifications.tsv`.

## Challenges

*To be written.*

## Bibliography

- Camacho C, Coulouris G, Avagyan V, Ma N, Papadopoulos J, Bealer K, Madden TL. 2009. BLAST+: architecture and applications. *BMC Bioinformatics* 10: 421. https://doi.org/10.1186/1471-2105-10-421
- O'Leary NA, Cox E, Holmes JB, et al. 2024. Exploring and retrieving sequence and metadata for species across the tree of life with NCBI Datasets. *Scientific Data* 11: 732. https://doi.org/10.1038/s41597-024-03571-y
- Shah N, Nute MG, Warnow T, Pop M. 2019. Misunderstood parameter of NCBI BLAST impacts the correctness of bioinformatics workflows. *Bioinformatics* 35(9): 1613–1614. https://doi.org/10.1093/bioinformatics/bty833

## Use of AI tools

*To be written from [`docs/ai-use-log.md`](docs/ai-use-log.md).*
