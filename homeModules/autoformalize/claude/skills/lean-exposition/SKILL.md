---
name: lean-exposition
description: Write a natural-language exposition of Lean 4 code as a LaTeX document, with a high-level overview and dependency structure, textbook-style statements and proofs, and an appendix spelling out every detail. Use when the user explicitly asks for a write-up, exposition, informal or natural-language version, "paper version", or LaTeX rendering of Lean files, sections, or declarations (e.g. "write up Flow.lean", "turn this theorem and its lemmas into a readable LaTeX document"). Not for proving, formalizing, reviewing or golfing Lean code, nor for a quick in-chat explanation of a single lemma.
argument-hint: <files, directories, sections or declaration names> [output path]
---

# Lean exposition

Turn the requested part of a Lean 4 project into a LaTeX document that a mathematician can
read without knowing Lean, and that someone holding the Lean code can check line by line.

The document has three layers, for three ways of reading:

1. **Overview**: what is proved, the strategy, and how the statements depend on each other.
2. **Main text**: definitions, statements and proofs in the style of a good textbook.
3. **Appendix**: the same proofs with every detail spelled out, plus the auxiliary statements
   and formalization notes that the main text leaves out.

The Lean code is the single source of truth. The value of this document over an ordinary
textbook treatment is that it describes *this* formalization: exactly these hypotheses, this
proof route, these auxiliary lemmas. A beautiful account of a different proof of a slightly
different theorem is a failure, even if it is correct mathematics.

## Workflow

### 1. Fix the scope

Resolve what was requested to concrete declarations: files, directories, `section`/`namespace`
blocks, `/-! ### ... -/` headed parts, or named declarations. For a named theorem "and what
leads to it", the scope is the theorem plus the project declarations it transitively uses.
If the request is ambiguous in a way that changes the document substantially, ask; otherwise
choose the natural reading and say which one you chose.

Project declarations *outside* the scope that the scope relies on are quoted: state them
precisely (as "Fact" or as a cited theorem with their Lean name), without proof. Results from
mathlib or other libraries are treated as known results, cited by their usual mathematical
name where one exists.

### 2. Survey

Run the outline script on the scope. It lists every declaration with its line range,
docstring, the project declarations its statement and proof use, `sorry` markers, a
dependency-respecting order, and out-of-scope dependencies:

```bash
python3 <skill-dir>/scripts/lean_outline.py <files or directories>          # Markdown
python3 <skill-dir>/scripts/lean_outline.py --json <files or directories>   # same, as JSON
```

The script is textual, so it works without building the project, but it can miss uses through
dot-notation, `simp` sets or automation. Use it as the map, then read all Lean code in scope
in full: statements *and* proofs. Also read:

- module docstrings and comments, which often record the intended mathematics and the reasons
  for deviations;
- informal sources if the project has them (`informal/`, `blueprint/`, a paper, a README).
  Take notation, names and numbering of results from there, so the exposition lines up with
  the source. Where source and Lean differ, follow the Lean code and note the difference.

Before writing, consult `references/reading-lean.md`. It covers how to read binders,
typeclass assumptions, junk-value conventions, common mathlib encodings, and tactic proofs as
mathematics. These are exactly the places where expositions drift from the code.

If a step of a proof is opaque (a bare `simp`, `aesop`, `fun_prop`, a long `refine` with
anonymous constructors), find out what it proves rather than guessing. When Lean LSP tools
are available (goal state at a position, hover), use them; otherwise reconstruct the goal
from the surrounding structure and verify the step by hand.

Do not edit the Lean sources, and do not rebuild or update the project; this is a read-only
task as far as the formalization is concerned.

### 3. Plan the document

Sort the declarations in scope into tiers. This decides what a reader of the main text sees.

- **Main**: definitions of mathematical objects, and theorems/lemmas that carry an idea of the
  proof. These appear in the main text with a proof.
- **Supporting**: lemmas a textbook would dismiss in a sentence ("one checks that ..."), such
  as bounds, continuity checks, and special cases. In the main text they are stated briefly
  or folded into the proof that uses them; their full statement and proof go in the appendix.
- **Technical**: API lemmas (`foo_apply`, `@[simp]` unfolding lemmas), auxiliary definitions
  that exist for the proof assistant's benefit (a bundled version of a map, a two-step
  construction), `example`s. Appendix only, except sanity-check examples that illuminate a
  definition, which make good Examples or Remarks.

For a scope of only a handful of declarations there is nothing to sort: everything is Main.

Then choose an order (a dependency-respecting one that also reads well; it need not be the
file order), group statements into sections by mathematical theme, and fix the notation:
one symbol per object, chosen as a mathematician would, defined once. Every declaration in
scope must end up somewhere in the document, at least in the appendix and the correspondence
table, so the reader can trust that nothing was skipped.

For a large scope (many files), write the plan down as the section skeleton of the `.tex`
file first, then fill it in section by section, re-reading the relevant Lean proofs as you go
rather than relying on what you remember from the survey.

### 4. Write

Start from `assets/template.tex` (theorem environments including `fact` for quoted results,
`\lean`, `\leanref`, `\details`, `\unproved`, section skeleton); the comments in it explain
how the macros behave. Details of each part are below.

Use `git rev-parse --short HEAD` (read-only) for the commit in the date line, if the project
is a git repository.

Unless the user names an output path, write to `exposition/<name>.tex` in the project
root, with a short name describing the scope (the file name for one file, otherwise the topic) (create the directory), following the project's own layout rules if it has any
(e.g. a CLAUDE.md that says where documents go).

### 5. Compile and check

Compile if a LaTeX toolchain is installed (`latexmk -pdf -interaction=nonstopmode -halt-on-error`,
or `pdflatex` twice) and fix errors, undefined references and badly overfull lines; leave the
`.tex` and `.pdf`, and remove the auxiliary files. If no toolchain is available, say so.

The log does not show everything. Render the pages that contain diagrams and tables to
images (`pdftoppm -png -r 70`) and look at them: arrows running through nodes, overlapping
labels and tables running off the page only show up there.

Then make one pass with the Lean code beside the document, statement by statement:

- Does each statement have exactly the hypotheses and conclusion of its Lean counterpart,
  nothing dropped, nothing added, quantifiers in the same order?
- Does each proof follow the route of the Lean proof, and does the appendix account for every
  step of it?
- Does every declaration in scope appear in the correspondence table?
- Is anything presented as proved that contains `sorry` or rests on an `axiom`?
- Does any non-ASCII character sit inside a `\lean{...}`? (`grep -nP '[^\x00-\x7F]'` on the
  `.tex` finds candidates; pdflatex will not complain.)
- Are the informal statements in the abstract, overview and remarks as accurate as the formal
  ones? This is where slips survive: a bound quoted with `M` where the code has `max(M, 0)`,
  a summary of a quoted result that merges two of its clauses.

### 6. Report

Tell the user where the files are, what the scope turned out to be (number of declarations,
what was quoted from outside), and anything they should know: unproved statements, places
where the Lean statement differs from the informal source or from what a mathematician would
expect, steps you could not fully reconstruct.

## The three parts

### Overview

Written last, read first. It should let a reader decide what to read and in which order.

- **Main results**: state the headline results informally but accurately, with forward
  references to the precise statements.
- **Strategy**: the idea of the proof in a few paragraphs, as one would explain it at a
  blackboard. Name the key steps and say which statement carries each.
- **Logical structure**: how the statements depend on each other. For up to roughly fifteen
  nodes, include a diagram; the script generates a layered TikZ picture to start from:

  ```bash
  python3 <skill-dir>/scripts/lean_outline.py --tikz --only name1,name2,... <scope>
  ```

  Restrict it with `--only` to the statements that are numbered in the main text (paths
  through omitted declarations are kept as direct arrows). Definitions usually do not need a
  node: nearly everything uses them and the arrows add clutter without information. Add
  results quoted from outside the scope by hand as dashed `given` nodes. Then rework it:

  - Each node carries the document's label and a description that identifies the statement
    on its own, so the diagram can be read before the text: what the statement *says* or
    which role it plays relative to the main result. "Proposition 5.4 / main theorem for
    finite-dimensional normed spaces" and "Proposition 5.3 / normalized case $x_0 = 0$,
    $f(0) = 0$" work; "Proposition 5.4 / finite-dimensional normed space" names a setting
    and leaves the reader guessing what is proved there.
  - Keep it compact and adjust positions until no arrow crosses a node.
  - Every arrow in the diagram is a real dependency, and every dependency between two nodes
    is shown or implied by a path.

  For larger developments, draw the diagram at the level of sections or files and add a table
  "statement / uses / used by". In both cases, add prose: a diagram shows *that* B uses A; the
  text should say *how* ("the Grönwall estimate enters only through the Lipschitz bound of
  Lemma 3.4"), without retelling the strategy paragraph.
- **Setting and conventions**: keep this short. List only notation and standing assumptions
  that the reader cannot guess. Anything one could reasonably meet in an undergraduate
  course is a prerequisite: do not define or gloss it (invertible operator, sup norm,
  operator norm, smooth), here or anywhere else in the main text. Do not report on the state
  of the formalization either. A handful of lines is the right size; for a small scope the section
  can be dropped.

The reader wants the mathematical content, not the formalization status. That everything is
proved is the default and needs no sentence; what the library does or does not contain, why
a construction was needed in Lean, and where the code sits in the project belong in the
formalization notes. The exception is unproved material (`sorry`, axioms): flag that
prominently in the overview.

### Main text

Write as for a graduate textbook or a careful paper: definitions, then statements with
proofs, in dependency order, with connecting prose that says what each result is for.

- **Statements** must be faithful translations: all hypotheses, all components of the
  conclusion, quantifiers in order. Use ordinary mathematical language and notation, not
  Lean syntax. Tie each one to its source with `\leanref{Full.Lean.name}{File.lean:line}`.
  If the Lean statement is more general or oddly shaped compared to the textbook version
  (an unneeded sign condition missing, a function total where one expects it on a subset),
  state what Lean states and add a Remark; do not silently normalize.
- **Proofs** follow the Lean proof's route at textbook granularity: the ideas, the key
  estimates and constructions, displayed computations where they matter, routine
  verifications dismissed in a phrase. If you know a slicker or more standard argument than
  the one formalized, the formalized one still goes in the proof; the alternative can be a
  remark. End each proof with `\details{app:label}` pointing to its detailed version.
- No tactic names, no Lean syntax, no mention of mathlib or of what the library does or does
  not provide in this part, beyond the `\leanref` tags. A reader should be able to forget
  that a proof assistant is involved.
- **Structure long proofs visibly.** When a proof has several stages, mark them (*Step 1:
  reduction to $M \ge 0$.*). When a statement has several conclusions or a proof verifies a
  list of conditions, check each in its own labelled paragraph or `enumerate` item, matching
  the numbering of the statement, so the reader can find where each condition is verified.
  Give every item its own entry even when two of them are immediate.
- **Examples.** When hypotheses are abstract (an operator satisfying some bound, a family
  with some property), a typical example right after the statement helps: the concrete
  object the hypothesis is modelled on. Mark it as illustration if it is not in the Lean
  code. The uses of a result elsewhere in the project are a good source.
- **Mathematics in the main text, encoding in the notes.** Artifacts of the encoding that do
  not change the meaning (clamping an argument to an interval, a bundled version of a map, a
  construction in several steps) do not appear in the main text at all, not even as a
  definition that is then explained away; they live in the appendix and formalization notes.
  Where the Lean statement really says something different from what one would expect (no
  sign condition, a map defined on the whole space, completeness not assumed), state exactly
  that in mathematical terms as part of the statement, and say no more: "for every real $M$",
  not "the formalization does not assume $M \ge 0$". If it has a consequence worth knowing,
  one remark phrased as mathematics, with a pointer to the formalization notes for the Lean
  side. Phrases like "the formal statement", "in the formalization", "another file of the
  project" are a sign that a sentence belongs in the notes. Quoted results are introduced
  as mathematics too ("we use the following fact"); the `\leanref` tag says where it lives.
- **Remarks are for things an expert would not see at once**: a hypothesis that is weaker or
  stronger than expected and what that entails, a difference from the standard argument or
  from the informal source, a degenerate case that the statement covers. Do not add remarks
  that explain standard technique (why an induction hypothesis must be quantified, why a
  constant is tracked) or restate what the proof just showed. When in doubt, leave it out;
  a few sharp remarks are worth more than many. The same goes for asides in running text
  ("no further assumption is made on ...", "this holds at every point, not only at ...") and
  for instantiating a result that was just stated.
- Statements with `sorry` in their proof, and axioms, are stated and marked `\unproved`,
  with whatever partial argument the code contains described as such.

### Appendix

The appendix is where a sceptical reader, or someone about to modify the Lean code, goes. It
has three sections.

**Detailed proofs.** One subsection per main-text statement, in the same order and linked
back to it, with supporting and technical statements stated in full (with `\leanref`) and
proved where they are needed. Here every step of the Lean proof is accounted for:

- each intermediate claim (`have`, `obtain`, each goal of a `refine`/`constructor`) is stated
  and justified;
- each computation that the code delegates to automation is carried out: show the algebra,
  the chain of inequalities, the cancellation, including the facts that make it legitimate
  (denominators nonzero, terms nonnegative);
- each side condition is discharged explicitly: continuity, integrability, measurability,
  membership in a domain, well-definedness;
- each library result is named, stated in words if it is not completely standard, with its
  Lean name via `\lean{...}`, and with a sentence on why its hypotheses hold;
- induction is set up explicitly: the statement being proved, what is generalized, base
  case, inductive step.

"Every detail" means that a reader can verify each step with pen and paper without having to
find an argument themselves. It does not mean transliterating tactics: "`rw [pow_succ']`"
is not a detail, "since $V^{n+1} = V \circ V^n$" is.

**Formalization notes.** How the mathematics is encoded and where the encoding differs from
the textbook formulation: total functions and junk values, auxiliary definitions and why they
exist, hypotheses that are present but unused, deviations from the informal source, and
workarounds that shape the code. This is the one place where Lean vocabulary is welcome.

**Correspondence table.** Every declaration in scope: its label in the document, its full
(namespace-qualified) Lean name, its file and line (paths relative to the project's source directory, as in
`Flow/Volterra.lean:56`). Include quoted out-of-scope declarations,
marked as such. Unnamed `example`s are listed as "(example)" with their line.

A statement in the document may be backed by several declarations (three operators defined
in one Definition; a definition together with its evaluation lemma); list all of them in its
`\leanref`. Conversely, a significant intermediate claim that is only a `have` inside a Lean
proof stays inside the proof in the document too (as a displayed, numbered equation or a
marked step), so that numbered statements and declarations keep corresponding.

## Faithfulness

Three failure modes are worth keeping in mind while writing, because each produces a document
that looks fine and is wrong.

*Normalizing the statement.* Lean statements carry conventions a textbook would not: total
functions with junk values, hypotheses only on a subset, coercions, clamping a real number to
an interval to evaluate a function defined there. When a convention does not affect the
meaning, translate it away and record it in the formalization notes. When it does (the
statement says something about `f` outside its natural domain, a division might be by zero, a
derivative is taken where the function need not be differentiable), the statement in the
main text must say what the Lean statement says, in mathematical language, with the Lean
side of the story in the formalization notes.

*Substituting the proof you know.* For classical results it is tempting to write the
standard proof from memory. Read what the Lean proof does: which lemma is applied to what,
what the induction is over, which estimate is used. If the formalization takes a detour, the
exposition takes it too, and the appendix can say why (often a library limitation).

*Overclaiming.* Do not present as proved what is `sorry`ed or assumed; do not say "it is
easy to see" in the appendix; do not claim that a library result says more than it does. If,
while reconstructing a step, you cannot see why it holds, say so in the report instead of
papering over it; you may have found something the user wants to know about.

## LaTeX conventions

- The document must compile with `pdflatex` as it stands. Lean identifiers go through
  `\lean{...}`, which prints its argument verbatim and breaks long names across lines. Keep
  its argument ASCII: no macros, and no Lean Unicode (`ℝ`, `∞`, `→`, `₀`), which pdflatex may
  drop silently. Render such expressions in math mode or in words instead ("`ContDiff` of
  order $\infty$ over $\R$").
- Results quoted without proof (library results the main text needs to cite, project
  declarations outside the scope) go in the `fact` environment.
- Number theorems, lemmas, definitions on one counter per section; label everything
  (`thm:`, `lem:`, `def:`, `app:`) and refer with `\cref`.
- Define macros for recurring notation in the preamble instead of repeating raw LaTeX.
- Give statements descriptive names in the optional argument where a mathematician would
  ("Grönwall bound", "Volterra operators are quasi-nilpotent"); the Lean name alone is not a
  name.
- Keep the abstract and overview free of Lean identifiers except for naming the files covered.
