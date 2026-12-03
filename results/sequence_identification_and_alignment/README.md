# Sequence Identification and Alignment (Loci 51–60)

## Overview

This directory contains the results of sequence identification and multiple sequence alignment for ten nucleotide loci (loci 51–60) across ten mammalian species. These analyses prepare the sequences for downstream phylogenetic analyses.

## Species

The ten species included in the analysis are:

- Ornithorhynchus anatinus (platypus)
- Monodelphis domestica (gray short-tailed opossum)
- Dasypus novemcinctus (nine-banded armadillo)
- Loxodonta africana (African elephant)
- Myotis brandtii (Brandt's bat)
- Tursiops truncatus (common bottlenose dolphin)
- Canis familiaris (dog)
- Tupaia belangeri (tree shrew)
- Mus musculus (house mouse)
- Pongo abelii (Sumatran orangutan)

## Input Data

The original nucleotide FASTA files are locus_51.fasta through locus_60.fasta. Each file contains sequences from the ten species.

The original input files were preserved and were not modified during analysis.

## Software

- BLAST+ 2.17.0+
- MAFFT v7.526

## Sequence Identification: BLAST

BLAST was used to identify candidate gene annotations for each locus. A local nucleotide database was constructed using the mouse GRCm39 reference CDS sequences.

The database was built with `makeblastdb`, and each locus was queried using `blastn` with the `blastn` task.

The top annotated hits were extracted from the BLAST output and used to assign candidate gene names to each locus.

| Locus | Candidate gene |
|---|---|
| 51 | Paqr5 |
| 52 | Angel1 |
| 53 | Snx19 |
| 54 | Map3k19 |
| 55 | Col4a1 |
| 56 | Cacna1f |
| 57 | Setx |
| 58 | Cacna1e |
| 59 | Fbn1 |
| 60 | Csmd2 |

These gene names represent candidate annotations based on the top BLAST hits. A top hit alone does not establish one-to-one orthology; additional assessment of sequence similarity, coverage, and potential paralogs may be necessary.

The mouse reference database was used for gene identification and annotation, not for phylogenetic inference.

## Multiple Sequence Alignment: MAFFT

Each locus was aligned independently using MAFFT with the `--auto` option.

The resulting alignments contain ten sequences each, with gaps introduced as needed to align homologous nucleotide positions.

| Locus | Gene | Alignment length (columns) |
|---|---|---:|
| 51 | Paqr5 | 990 |
| 52 | Angel1 | 1,998 |
| 53 | Snx19 | 3,019 |
| 54 | Map3k19 | 3,987 |
| 55 | Col4a1 | 5,077 |
| 56 | Cacna1f | 5,947 |
| 57 | Setx | 8,121 |
| 58 | Cacna1e | 6,949 |
| 59 | Fbn1 | 8,625 |
| 60 | Csmd2 | 10,639 |

Alignment lengths represent the number of columns, including gap characters, rather than ungapped sequence lengths.

## Directory Contents

- `blast/`: Original BLAST output reports and extracted top-hit summaries for each locus.
- `alignments/`: MAFFT-aligned FASTA files for each locus.
- `gene_identifications.tsv`: Summary of candidate gene annotations.
- `alignment_lengths.tsv`: Summary of alignment lengths.

## Role in the Phylogenetic Analysis

These alignments will be used in downstream phylogenetic analyses, including individual gene tree inference and concatenated or species-tree approaches.

The broader project investigates the evolutionary relationship of the tree shrew (*Tupaia belangeri*) to rodents and primates.

## Reproducibility

The BLAST database was generated from the mouse GRCm39 reference CDS FASTA using `makeblastdb`. Each original locus FASTA file was queried independently using `blastn`.

Each locus FASTA file was also aligned independently using MAFFT:

`mafft --auto input.fasta > aligned_output.fasta`

The original input sequences and the reference CDS FASTA are separate from the result files in this directory.

