#!/usr/bin/env python3
#################################################
##### Step 06 helper - draw one rooted tree #####
##### with its support values (Bio.Phylo) #######
##### Group 6, CISC 4020 ########################
#################################################

### what this does: draws one rooted Newick tree with its branch support, focal taxa in colour, as PNG and PDF,
###                 and writes each clade's support to a table
### called by: scripts/06_plot.sh (run that, not this)
### software: Biopython (Bio.Phylo) and matplotlib; install: conda install -c conda-forge -c bioconda biopython matplotlib

import argparse
import sys

### draw without a screen (erdos has none): the Agg backend writes image files only
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from Bio import Phylo

### read the options the shell script passes
parser = argparse.ArgumentParser(description="draw one rooted tree with its support values")
parser.add_argument("--tree", required=True, help="rooted Newick tree")
parser.add_argument("--out", required=True, help="output prefix: writes <out>.png, <out>.pdf and <out>_supports.tsv")
parser.add_argument("--title", required=True, help="figure title")
parser.add_argument("--support", required=True, choices=["ufboot", "lpp"], help="what the branch labels are: UFBoot (0-100) or LPP (0-1)")
parser.add_argument("--outgroup", required=True, help="the taxon the tree is rooted on")
parser.add_argument("--focal", nargs="+", default=[], help="taxa drawn in colour")
parser.add_argument("--cladogram", action="store_true", help="draw every branch the same length (when lengths are missing, or too short to label)")
parser.add_argument("--no-support", action="store_true", help="draw no support values (for a figure that shows branch lengths)")
args = parser.parse_args()

### read the tree; Bio.Phylo stores a numeric label on an internal node as its support ("confidence"),
### but keep any label it left as a name too
tree = Phylo.read(args.tree, "newick")
for clade in tree.find_clades():
    if not clade.is_terminal() and clade.confidence is None and clade.name:
        try:
            clade.confidence = float(clade.name)
            clade.name = None
        except ValueError:
            pass

### stop unless the tree is rooted on the outgroup: the root has two children, one of them the outgroup alone
children = tree.root.clades
if len(children) != 2 or not any(c.is_terminal() and c.name == args.outgroup for c in children):
    sys.exit(f"{args.tree} is not rooted on {args.outgroup}: the root's children are {[c.name or 'clade' for c in children]}")

### order the branches so the larger clade is drawn below (easier to read)
tree.ladderize()

### write each clade's support to a table (the clade named by its taxa, sorted), for the README and step 07
### (not for a figure drawn without support: its tree's table is written by the figure that shows support)
if not args.no_support:
    with open(f"{args.out}_supports.tsv", "w") as table:
        table.write("clade\tsupport\n")
        for clade in tree.get_nonterminals():
            if clade is not tree.root and clade.confidence is not None:
                taxa = ",".join(sorted(t.name for t in clade.get_terminals()))
                table.write(f"{taxa}\t{clade.confidence:g}\n")

### a cladogram: drop every branch length, so Bio.Phylo draws each branch one unit long
if args.cladogram:
    for clade in tree.find_clades():
        clade.branch_length = None

### the label on each internal branch: UFBoot as a whole number, LPP with two decimals; none on the root or tips
def support_label(clade):
    if args.no_support or clade.is_terminal() or clade is tree.root or clade.confidence is None:
        return None
    return f"{clade.confidence:.0f}" if args.support == "ufboot" else f"{clade.confidence:.2f}"

### species names with spaces; the focal taxa in colour, so they are easy to find on a slide
def tip_label(clade):
    return clade.name.replace("_", " ") if clade.is_terminal() else None

focal = {name.replace("_", " ") for name in args.focal}

def tip_colour(label):
    return "#c0392b" if label in focal else "black"

### draw the tree: 0.5 inch per taxon, so ten names sit apart at font size 12
### show_confidence=False: Bio.Phylo would otherwise write each support value mid-branch, on the line;
### the script writes them itself below, beside each node
plt.rcParams["font.size"] = 12
n_taxa = len(tree.get_terminals())
fig, ax = plt.subplots(figsize=(9, 0.5 * n_taxa + 1.5))
Phylo.draw(tree, axes=ax, do_show=False, show_confidence=False, label_func=tip_label, label_colors=tip_colour)

### find where Bio.Phylo drew each node: x is the node's depth, computed as Bio.Phylo does it (unit lengths when there are none);
### y of a tip is where its name was drawn, and y of an internal node is midway between its first and last child, as in Bio.Phylo
depths = tree.depths()
if not max(depths.values()):
    depths = tree.depths(unit_branch_lengths=True)
tip_y = {text.get_text().strip(): text.get_position()[1] for text in ax.texts}
node_y = {}
def place(clade):
    if clade.is_terminal():
        node_y[clade] = tip_y[tip_label(clade)]
    else:
        for child in clade.clades:
            place(child)
        node_y[clade] = (node_y[clade.clades[0]] + node_y[clade.clades[-1]]) / 2
place(tree.root)

### write each support value just right of its node, on a white box so no line crosses it
for clade in tree.get_nonterminals():
    label = support_label(clade)
    if label:
        ax.annotate(label, (depths[clade], node_y[clade]), xytext=(3, 0), textcoords="offset points",
                    ha="left", va="center", fontsize=10, bbox=dict(facecolor="white", edgecolor="none", pad=0.5))

### axis labels: branch lengths on a phylogram, none on a cladogram; the taxa need no axis
ax.set_ylabel("")
ax.set_yticks([])
if args.cladogram:
    ax.set_xlabel("")
    ax.set_xticks([])
else:
    ax.set_xlabel("substitutions per site")
for side in ("top", "right", "left"):
    ax.spines[side].set_visible(False)
if args.cladogram:
    ax.spines["bottom"].set_visible(False)

### the title says what the branch labels are
support_name = "UFBoot (%)" if args.support == "ufboot" else "local posterior probability"
labels = "branch lengths to scale, no support values" if args.no_support else f"branch labels: {support_name}"
ax.set_title(f"{args.title}\nrooted on {args.outgroup.replace('_', ' ')}; {labels}", fontsize=12)

### save the figure as PNG (for slides) and PDF (scalable)
fig.tight_layout()
fig.savefig(f"{args.out}.png", dpi=300)
fig.savefig(f"{args.out}.pdf")
print(f"wrote {args.out}.png, {args.out}.pdf" + ("" if args.no_support else f", {args.out}_supports.tsv"))
