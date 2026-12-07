# Tutorial templates: the full page and the README entry

Each step has a **full page**, `docs/tutorial/NN_<step>.md`, and a **short entry** under `## Step-by-step` in `README.md`, in run order. The four things the spec requires for every step ("Repository Requirements", item 2) are **Tool**, **Options**, **Caveats** and **Command**: the page gives them in full, the entry one line each.

## Full page (`docs/tutorial/NN_<step>.md`)

Links are relative to `docs/tutorial/` (`../../scripts/...`).

~~~markdown
# Step NN — <title>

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

## README entry

~~~markdown
### Step NN — <title>
**Tool:** <tool> (<Author year>). **Key options:** <the two or three that matter>. **Caveat:** <the main one>.
```bash
<the step's main command, copied exactly from the script>
```
**Result:** <the finding in one sentence>. → [full step](docs/tutorial/NN_<step>.md)
~~~

A one-off command no script runs (`git clone`, `conda activate bioinformatics`) goes in a ```console block, which the check skips.
