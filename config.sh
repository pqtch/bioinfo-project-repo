# config.sh — the one file a group edits to run this pipeline on its own loci.
# Every script in scripts/ sources it. Taxon names must match the FASTA headers in DATA_DIR exactly.

### folder holding the unaligned loci, one FASTA file per locus (*.fasta), same species in each
DATA_DIR="data/raw"

### the outgroup used to root every tree (spec step 7)
OUTGROUP="Ornithorhynchus_anatinus"

### the research question: exactly three taxa whose arrangement each tree is asked about (step 07)
### group 6 asks where the treeshrew sits: with the primate, with the rodent, or neither
FOCAL_TAXA="Tupaia_belangeri Pongo_abelii Mus_musculus"

### the BLAST reference: an NCBI genome accession whose coding sequences (CDS) the loci are searched against
### GCF_000001635.27 is the mouse genome, GRCm39
BLAST_REF_ACCESSION="GCF_000001635.27"

### where the BLAST database is built: outside the repo, because it is large and not a result
BLAST_DB_DIR="${BLAST_DB_DIR:-$HOME/blast_db}"

### CPU threads for IQ-TREE; keep it small on the shared class server
THREADS=4

### a fixed random seed, so IQ-TREE's searches and bootstraps give the same result on every run
SEED=12345
