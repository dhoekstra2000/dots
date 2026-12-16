---
name: autoformalize
description: Formalize natural-language mathematics from informal/ (PDF, TeX or Markdown) into Lean 4 + mathlib in reviewed phases.
argument-hint: <source-file> [section/chapter]
---

Formalize: $ARGUMENTS

## Phase 1: Normalize the source
Read the source (for PDFs, read the pages directly; transcribe formulas into LaTeX).
Write `blueprint/<source-name>.md` listing every definition, lemma, theorem and
corollary in the requested range as numbered items, each with:
label, statement (LaTeX), dependencies on other items, proof sketch, and any
implicit conventions or hypotheses the author leaves unstated.
List ambiguities at the top. Then STOP and ask me to proofread the blueprint.

## Phase 2: Map to mathlib
For each item, search mathlib. Add to the blueprint: existing mathlib name (if any),
or the planned Lean definition, plus any convention differences.

## Phase 3: Statements only
Write the Lean file(s): definitions and theorem statements, every proof `sorry`.
It must compile. For each new definition add sanity checks (`example`s showing a
simple instance satisfies it, and that the hypotheses of each main theorem are
jointly satisfiable). Then STOP and show me a table:
informal label | Lean name | Lean statement | notes on any deviation.
Wait for approval. After approval, mark each approved statement with `-- FROZEN`,
commit, and tag `statements-<source-name>`.

## Phase 4: Proofs
In dependency order, replace each `sorry`. Follow the informal proof's structure
with intermediate `have`s/lemmas. Use MCP goal inspection; commit after each theorem.
If stuck after several genuinely different approaches, leave the `sorry`, record
what was tried in the blueprint, and move on.

## Phase 5: Audit
Run `scripts/check.sh`. Report: proved items, remaining sorries, axioms used, and
`git diff statements-<source-name> -- Formalization/` restricted to statement lines
(should be empty).