#!/usr/bin/env python3
#################################################
##### Step 07 helper - compare trees: RF ########
##### distance and the focal-taxa vote ##########
##### Group 6, CISC 4020 ########################
#################################################

### what this does: reads every tree, finds its clades as if rooted on the outgroup, then
###   1. the Robinson-Foulds (RF) distance between the concatenation and ASTRAL trees, and each clade of either with its support;
###   2. each gene tree's RF distance to both;
###   3. which two of the three focal taxa each tree puts together (the vote), with the support of that clade
### called by: scripts/07_compare.sh (run that, not this); --self-test checks the logic on small trees
### software: Biopython (Bio.Phylo); install: conda install -c conda-forge -c bioconda biopython

import argparse
import glob
import io
import os
import sys

from Bio import Phylo

### a clade counts as well supported at UFBoot >= 95 (IQ-TREE trees) or LPP >= 0.95 (ASTRAL tree)
THRESHOLD = {"ufboot": 95.0, "lpp": 0.95}


def support(clade):
    """the clade's support: Bio.Phylo stores a numeric internal label as confidence; fall back to the label"""
    if clade.confidence is not None:
        return float(clade.confidence)
    try:
        return float(clade.name)
    except (TypeError, ValueError):
        return None


def rooted_clades(tree, outgroup):
    """every clade of the tree as if rooted on the outgroup: {frozenset of taxa: support}.

    Works for any rooting of the input (IQ-TREE and ASTRAL write unrooted trees from an arbitrary taxon):
    each internal branch splits the taxa in two, and the side without the outgroup is the rooted clade.
    Leaves out single taxa and the clade of all taxa but the outgroup, which every tree has."""
    taxa = frozenset(t.name for t in tree.get_terminals())
    if outgroup not in taxa:
        sys.exit(f"outgroup {outgroup} is not in the tree")
    clades = {}
    for clade in tree.get_nonterminals():
        inside = frozenset(t.name for t in clade.get_terminals())
        side = inside if outgroup not in inside else taxa - inside
        if 2 <= len(side) <= len(taxa) - 2:
            ### the same clade can appear twice (both children of a root on that branch); keep a support if either has one
            if clades.get(side) is None:
                clades[side] = support(clade)
    return taxa, clades


def focal_arrangement(clades, focal):
    """which pair of the three focal taxa the tree puts together, and that clade's support.

    A pair is together when their smallest common clade does not hold the third taxon. Clades of a rooted tree are
    nested or apart, so the clades holding both form a chain and the smallest is their common ancestor."""
    a, b, c = focal
    for x, y, z in ((a, b, c), (a, c, b), (b, c, a)):
        holding = [s for s in clades if x in s and y in s]
        if holding:
            smallest = min(holding, key=len)
            if z not in smallest:
                return "+".join(sorted((x, y))), clades[smallest]
    ### no pair has its own clade: the three meet at one node (a polytomy)
    return "unresolved", None


def rf_distance(clades_1, clades_2):
    """Robinson-Foulds distance: the number of clades found in one tree and not the other"""
    return len(set(clades_1) ^ set(clades_2))


def fmt(value):
    return "" if value is None else f"{value:g}"


def self_test():
    """check the logic on five-taxon trees whose answers are known; exits 1 on a failure"""
    def read(newick):
        return Phylo.read(io.StringIO(newick), "newick")
    focal = ["A", "B", "C"]
    ### the same unrooted tree, written from the outgroup's side and from taxon A's side: clades AB (90) and ABC (70)
    _, from_outgroup = rooted_clades(read("(O,(D,((A,B)90,C)70));"), "O")
    _, from_a = rooted_clades(read("(A,B,(C,(D,O)70)90);"), "O")
    other = rooted_clades(read("(O,(D,((A,C)95,B)60));"), "O")[1]
    polytomy = rooted_clades(read("(O,(D,(A,B,C)80));"), "O")[1]
    checks = [
        ("clades do not depend on how the tree is written", from_outgroup == from_a == {frozenset("AB"): 90.0, frozenset("ABC"): 70.0}),
        ("A+B voted, with its support", focal_arrangement(from_a, focal) == ("A+B", 90.0)),
        ("A+C voted in another tree", focal_arrangement(other, focal) == ("A+C", 95.0)),
        ("a polytomy votes for no pair", focal_arrangement(polytomy, focal) == ("unresolved", None)),
        ("RF 0 for the same tree", rf_distance(from_outgroup, from_a) == 0),
        ("RF 2 for one different clade", rf_distance(from_outgroup, other) == 2),
    ]
    failed = [name for name, ok in checks if not ok]
    for name, ok in checks:
        print(f"{'ok  ' if ok else 'FAIL'} {name}")
    if failed:
        sys.exit(f"self-test failed: {len(failed)} of {len(checks)} checks")


def main():
    parser = argparse.ArgumentParser(description="RF distances and the focal-taxa vote")
    parser.add_argument("--self-test", action="store_true", help="check the logic on small trees and exit")
    parser.add_argument("--gene-trees", help="folder of gene trees (*.treefile), UFBoot support")
    parser.add_argument("--concat", help="concatenation tree, UFBoot support")
    parser.add_argument("--astral", help="ASTRAL tree, LPP support")
    parser.add_argument("--outgroup")
    parser.add_argument("--focal", nargs=3, metavar="TAXON")
    parser.add_argument("--out", help="output folder")
    parser.add_argument("--lengths", help="optional table locus<TAB>sites (step 02's alignment_lengths.tsv): adds each vote's sites")
    args = parser.parse_args()

    if args.self_test:
        self_test()
        return
    for name in ("gene_trees", "concat", "astral", "outgroup", "focal", "out"):
        if getattr(args, name) is None:
            parser.error(f"--{name.replace('_', '-')} is required")

    ### read every tree: (name, kind of support, taxa, clades)
    trees = []
    gene_files = sorted(glob.glob(os.path.join(args.gene_trees, "*.treefile")))
    if not gene_files:
        sys.exit(f"no *.treefile in {args.gene_trees}")
    for path in gene_files:
        name = os.path.basename(path)[: -len(".treefile")]
        trees.append((name, "ufboot") + rooted_clades(Phylo.read(path, "newick"), args.outgroup))
    trees.append(("concatenation", "ufboot") + rooted_clades(Phylo.read(args.concat, "newick"), args.outgroup))
    trees.append(("astral", "lpp") + rooted_clades(Phylo.read(args.astral, "newick"), args.outgroup))

    ### stop unless every tree has the same taxa, the focal taxa among them
    taxa = trees[0][2]
    for name, _, tree_taxa, _ in trees:
        if tree_taxa != taxa:
            sys.exit(f"{name} has different taxa: {sorted(tree_taxa ^ taxa)}")
    missing = set(args.focal) - taxa
    if missing:
        sys.exit(f"focal taxa not in the trees: {sorted(missing)}")
    n = len(taxa)
    max_rf = 2 * (n - 3)
    clades = {name: c for name, _, _, c in trees}

    ### 1. RF distance between the concatenation and ASTRAL trees, normalized by its maximum 2(n - 3)
    rf = rf_distance(clades["concatenation"], clades["astral"])
    with open(os.path.join(args.out, "rf.tsv"), "w") as f:
        f.write("tree_1\ttree_2\trf\tmax_rf\tnormalized_rf\n")
        f.write(f"concatenation\tastral\t{rf}\t{max_rf}\t{rf / max_rf:.4f}\n")

    ### every clade of either tree, whether the other has it, and its support in each (blank where absent)
    with open(os.path.join(args.out, "clades_compared.tsv"), "w") as f:
        f.write("clade\tin_concatenation\tin_astral\tufboot_concatenation\tlpp_astral\n")
        for clade in sorted(set(clades["concatenation"]) | set(clades["astral"]), key=lambda s: (len(s), sorted(s))):
            in_c, in_a = clade in clades["concatenation"], clade in clades["astral"]
            f.write(f"{','.join(sorted(clade))}\t{'yes' if in_c else 'no'}\t{'yes' if in_a else 'no'}\t"
                    f"{fmt(clades['concatenation'].get(clade))}\t{fmt(clades['astral'].get(clade))}\n")

    ### 2. each gene tree's RF distance to the concatenation and ASTRAL trees
    with open(os.path.join(args.out, "gene_tree_rf.tsv"), "w") as f:
        f.write("locus\trf_to_concatenation\trf_to_astral\tmax_rf\n")
        for name, kind, _, c in trees[:-2]:
            f.write(f"{name}\t{rf_distance(c, clades['concatenation'])}\t{rf_distance(c, clades['astral'])}\t{max_rf}\n")

    ### each locus's number of alignment sites, if given: concatenation weighs a locus by its sites, ASTRAL counts each gene tree once
    sites = {}
    if args.lengths:
        with open(args.lengths) as f:
            next(f)
            for line in f:
                locus, count = line.rstrip("\n").split("\t")
                sites[locus] = int(count)
        missing = [name for name, _, _, _ in trees[:-2] if name not in sites]
        if missing:
            sys.exit(f"no length in {args.lengths} for {missing}")

    ### 3. the focal-taxa vote: every tree's arrangement and support (and a gene tree's sites, blank for the other two)
    votes = []
    with open(os.path.join(args.out, "focal_votes.tsv"), "w") as f:
        f.write("tree\tarrangement\tsupport\twell_supported\tsites\n")
        for name, kind, _, c in trees:
            arrangement, value = focal_arrangement(c, args.focal)
            well = value is not None and value >= THRESHOLD[kind]
            votes.append((name, arrangement, well))
            f.write(f"{name}\t{arrangement}\t{fmt(value)}\t{'yes' if well else 'no'}\t{sites.get(name, '')}\n")

    ### the tally of the gene trees: every arrangement, even one with no votes, so the table always has the three rows
    a, b, c = args.focal
    arrangements = ["+".join(sorted(p)) for p in ((a, b), (a, c), (b, c))]
    gene_votes = votes[:-2]
    if any(v[1] == "unresolved" for v in gene_votes):
        arrangements.append("unresolved")
    with open(os.path.join(args.out, "focal_tally.tsv"), "w") as f:
        f.write("arrangement\tgene_trees\twell_supported\tsites\tshare_of_sites\n")
        total = sum(sites.get(v[0], 0) for v in gene_votes)
        for arrangement in arrangements:
            count = sum(1 for v in gene_votes if v[1] == arrangement)
            strong = sum(1 for v in gene_votes if v[1] == arrangement and v[2])
            arr_sites = sum(sites.get(v[0], 0) for v in gene_votes if v[1] == arrangement)
            share = f"{arr_sites / total:.3f}" if total else ""
            f.write(f"{arrangement}\t{count}\t{strong}\t{arr_sites if sites else ''}\t{share}\n")

    ### check: the tally adds up to the number of gene trees
    if sum(1 for v in gene_votes if v[1] in arrangements) != len(gene_files):
        sys.exit("the tally does not add up to the number of gene trees")
    print(f"compared {len(gene_files)} gene trees, the concatenation tree and the ASTRAL tree ({n} taxa)")


if __name__ == "__main__":
    main()
