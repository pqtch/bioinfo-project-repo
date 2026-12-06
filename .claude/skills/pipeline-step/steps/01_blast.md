# 01 — identify the loci with BLAST

**Spec:** `docs/assignment.md`, Analysis Instructions step 2. **Script:** `scripts/01_blast.sh`. **Writes:** `results/01_blast/`.
**Replaces:** `scripts/run_blast.sh`

**Reads:** `data/raw/*.fasta`; `BLAST_REF_ACCESSION`, `BLAST_DB_DIR` from `config.sh`.

**Method.** Download the reference genome's coding sequences with NCBI Datasets (`datasets download genome accession "$BLAST_REF_ACCESSION" --include cds`), build a nucleotide database once (`makeblastdb -dbtype nucl -parse_seqids`) in `BLAST_DB_DIR` (outside the repo), then `blastn` each locus against it. Each CDS header carries `[gene=Xxx]`, which names the gene.

**Options to explain.** `-task blastn` vs the default `megablast` (more sensitive for cross-species hits); `-evalue`; `-max_target_seqs`; `-outfmt "6 qseqid sseqid pident length evalue bitscore stitle"` (one row per hit, easy to parse, unlike the default report).

**Outputs.** `<locus>_blast.tsv` (all hits); `gene_identifications.tsv` (`locus`, `gene`, `top_hit_pident`, `top_hit_evalue`): the gene is the one most of the locus's species hit best.

**Caveats.** Searching a single reference (mouse) names the gene by its mouse ortholog; paralogs (e.g. `Cacna1e` vs `Cacna1f`) can score close, so report the identity and e-value, not just the name. The gene's *function* (needed for the locus table) comes from NCBI Gene or UniProt, cited, not from BLAST.

**Check after the run.** One gene per locus; every species of a locus hits the same gene; compare with Theda's `results/sequence_identification_and_alignment/gene_identifications.tsv`.
