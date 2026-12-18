# Reading Lean/mathlib as mathematics

Lean statements are more explicit than textbook statements in some places and silently
different in others. This file lists the patterns that most often cause an exposition to say
something the formalization does not. Skim the table of contents and read what applies.

1. Statements: binders, typeclasses, hypotheses
2. Total functions and junk values
3. Encodings that have a standard mathematical name
4. Tactics: what they hide and how to render them
5. Things that are not mathematics

## 1. Statements: binders, typeclasses, hypotheses

- Instance arguments are hypotheses. `[NormedAddCommGroup E] [NormedSpace ℝ E] [CompleteSpace E]`
  is "let `E` be a real Banach space"; drop `[CompleteSpace E]` and it is only a normed space.
  Translate the exact set of instances, and look at `variable` lines and `omit`/`include`
  above the declaration, since they add or remove hypotheses invisibly.
- Report hypotheses the way they are stated, also when they look odd: a constant `M : ℝ` with no
  sign condition, a Lipschitz constant in `ℝ≥0`, `n : ℕ` allowed to be `0`. If the statement
  holds for a degenerate case, the exposition should not exclude it.
- A hypothesis that the proof never uses is still part of the statement. Keep it, and mention
  in the appendix that it is unused.
- `∃ x, P x ∧ Q x` chains and anonymous-constructor conclusions: list every component of the
  conclusion. Dropped conjuncts are the most common silent weakening.
- Explicit arguments that are proofs (`(hY : ContDiff ℝ ∞ Y)` passed to a `def`) mean the
  object is only defined under that hypothesis; say "for smooth `Y`, define ...".
- Universe constraints (`{Z F : Type u}`) are not mathematics; at most one sentence in the
  formalization notes.

## 2. Total functions and junk values

Lean functions are total; partiality is simulated by conventions. If a statement's meaning
depends on one of these, state the convention in the main text; otherwise in the appendix.

- `x / 0 = 0`, `0⁻¹ = 0`, `Real.sqrt` and `Real.log` of negatives, natural-number subtraction
  truncating at `0`, `n / m` on `ℕ` rounding down.
- `fderiv`/`deriv` are `0` where the function is not differentiable; `∫` is `0` for
  non-integrable integrands; `ContinuousLinearMap.inverse` is `0` on non-invertible maps;
  `tsum` is `0` for non-summable families; `Classical.choose`/`Exists.choose` and `if h : ..`
  definitions pick arbitrary values outside the intended domain.
- "A function on `U`" is usually a total function `f : E → F` with hypotheses only on `U`
  (`ContDiffOn ℝ ∞ f U`, `∀ x ∈ U, ...`). Say "a map `f : E → F` that is smooth on `U`", not
  "a smooth map `f : U → F`", when the difference is visible in the statement (e.g. `fderiv`
  at a boundary point, or conclusions about `f` outside `U`).
- `ContDiffOn`, `fderivWithin`, `derivWithin`, `HasDerivWithinAt`: derivatives relative to a
  set; one-sided at endpoints of intervals.
- `∫ x in a..b` is the oriented interval integral (defined also for `b < a`).

## 3. Encodings that have a standard mathematical name

Render these by their mathematical name in the main text; explain the encoding once in the
formalization notes.

| Lean | Mathematics |
|---|---|
| `ContDiff ℝ ∞ f` (`open scoped ContDiff`) | `f` is smooth (C^∞). `ContDiff ℝ ω`/`⊤` (recent mathlib) is analytic: check which |
| `ContDiff ℝ n f` | `f` is C^n |
| `E →L[ℝ] F`, `E ≃L[ℝ] F` | bounded linear maps, linear homeomorphisms |
| `f.IsInvertible` for `f : E →L[ℝ] F` | `f` is a linear homeomorphism (bounded inverse) |
| `C(X, E)` with `X` compact | continuous maps with the sup norm |
| `Set.Icc a b`, `Ioo`, `Ico`, `Ici`.. | `[a,b]`, `(a,b)`, `[a,b)`, `[a,∞)` |
| `x : Set.Icc 0 1` then `(x : ℝ)` | a point of `[0,1]`, regarded as a real number |
| `Set.projIcc a b h t` | `t` clamped to `[a,b]`: used to evaluate a function on `[a,b]` at a real argument |
| `Filter.Tendsto f l l'`, `∀ᶠ x in 𝓝 a, P x` | limits; "for all `x` near `a`" |
| `HasFDerivAt f f' x`, `HasDerivAt` | `f` is (Fréchet) differentiable at `x` with derivative `f'` |
| `LipschitzWith K f` | `f` is `K`-Lipschitz (globally) |
| `HasCompactSupport f`, `tsupport f` | compact support; closure of the support |
| `Function.uncurry X : ℝ × E → E` | the family `X_t(x)` as a map of the pair `(t,x)`; "jointly smooth" |
| `f =ᶠ[𝓝 x] g`, `Set.EqOn f g s` | `f = g` near `x`; `f = g` on `s` |
| `↑x`, `(x : ℝ)`, `Subtype.val` | coercions: usually invisible in mathematics |
| `fun x => ..`, `∘`, `Prod.fst`/`.1` | write the map; components of a pair |
| `structure Foo ... : Prop` with fields | a definition "`φ` is a Foo if (i) ..., (ii) ..." with one item per field |

Coercions and bundling are invisible in good mathematical prose, but check that each one is
harmless: a coercion `ℕ → ℝ` inside a subtraction, or a restriction to a subtype, can change
what is being said.

## 4. Tactics: what they hide and how to render them

The exposition explains *why* each step holds, never *which tactic* closed it. Tactic names
do not belong in the main text, and in the appendix only inside the formalization notes.

- `simp`, `simpa`, `aesop`, `tauto`, `omega`, `linarith`, `nlinarith`, `positivity`, `gcongr`,
  `ring`, `field_simp`, `norm_num`, `fun_prop`, `continuity`, `measurability`: each certifies a
  fact that a human can check. In the main text: "a direct computation", "by monotonicity",
  or nothing at all. In the appendix: do the computation, name the monotonicity being used,
  show the inequality chain.
- If you cannot tell what an automation step proved, look at the goal before and after it
  (Lean LSP goal tools, if the session has them) rather than guessing. If no tool is available,
  reconstruct the goal from the surrounding `have`/`refine`/`calc` structure and verify the
  step by hand.
- `have h : P := ...` is an intermediate claim: a sentence, or a displayed "Claim" if it is
  reused. `obtain ⟨x, hx⟩ := ...` is "choose `x` such that ...". `refine ⟨_, _, ?_⟩` is
  "we take ... and it remains to show ...". `induction n generalizing s` is induction on `n`
  with the statement quantified over all `s`: say so, since the generality matters.
  `calc` blocks are displayed chains. `filter_upwards`/`Eventually` arguments are "for all
  points sufficiently close to ...".
- `set x := e with hx`, `change`, `show`, `rw [show a = b from ..]`, `convert`, `congr`,
  `ext`: bookkeeping. `ext` is "it suffices to check pointwise"; the rest usually vanish,
  unless they hide a non-trivial identification.
- `exact foo bar baz` with a library lemma `foo`: state what `foo` says in words and why its
  hypotheses hold here. Checking side conditions (continuity, integrability, nonnegativity,
  membership in a set) is what the appendix is for.
- `Classical.choose`, `choose f hf using h`: "for each `x` choose `f(x)` such that ..."
  (axiom of choice; worth one remark if the choice is used to *define* something).

## 5. Things that are not mathematics

`@[simp]`/`@[fun_prop]` attributes, `omit ... in`, `set_option maxHeartbeats`, `noncomputable`,
`private`/`protected`, universe declarations, elaboration workarounds, `open` commands, and
performance comments. None of these belong in the main text. Workarounds that change the shape
of the development (for example an object built in two steps because the direct construction
times out) get one sentence in the formalization notes, so that a reader comparing the text
with the code is not confused.

`example`s are not results. Those documenting sanity checks (non-vacuity of a definition,
satisfiability of hypotheses, a counterexample) are worth rendering as Examples or Remarks next
to the definition or theorem they test; skip the rest.
