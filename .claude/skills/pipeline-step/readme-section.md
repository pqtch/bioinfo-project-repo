# README section template

One section per step, under `## Step-by-step` in `README.md`, in run order. The four things the spec requires for every step ("Repository Requirements", item 2) are **Tool**, **Options**, **Caveats** and **Command**.

~~~markdown
### Step NN — <title>

**Script:** [`scripts/NN_<step>.sh`](scripts/NN_<step>.sh) · **Writes:** `results/NN_<step>/` · **Spec step:** <n>

**Tool.** <what the tool is and what it does, in 2–3 plain sentences> (<Author year>, see Bibliography).

**Why this tool.** <one or two sentences; other options go in the About section>

**Options.**
| Option | What it does | Our value |
|---|---|---|
| `--flag` | <what it controls> | <value and why> |

**Caveats.**
- <a limit of the tool or method>
- <what in the data could mislead it, and what the script checks>

**Command.**
```bash
<the lines from the script, copied exactly; .githooks/pre-commit refuses any that differ>
```

**Result.** <what this step found, pointing at the results file that holds the numbers>
~~~

A one-off command no script runs (`git clone`, `conda activate bioinformatics`) goes in a ```console block, which the check skips.
