# Verification record

This preview is based on NextFFTlab v0.2.0, commit `cf5de0a83461a0df993ef98908bdf969f246dc2f`. The Python distribution uses the prerelease version `0.3.0rc1`. Verification repeated the existing Phase 3 claims and search boundaries.

| Check | Outcome |
| --- | --- |
| Clean Python environment | CPython 3.13.3, NumPy 2.5.5, SciPy 1.18.1, pytest 9.2.0 and z3-solver 4.15.4.0. |
| Regression suite with Z3 installed | 290 passed, including all 284 pre-existing tests, six Phase 3 tests and the required historical Z3 regression. Zero skips. |
| Existing CLI benchmark smoke check | Produced all 35 rows with `--max-power 7 --repeats 2`. |
| Positive integer seven-weight search | C++20 on GCC 13.3. At total at most 663, zero accepted tuples across 5,504,083,117 attempted extensions. At total at most 664, two accepted tuples across 5,594,548,979 attempted extensions. Python anchor reruns and the C++ two-anchor scan agreed with the archived counts and candidates. |
| Linear NTT and signed relations | Both optimal tuples passed all 16,384 basis pairs each. Z3 returned UNSAT for a nonzero relation over the integers and SAT modulo 1024 for each tuple. The accepted linear NTT uses length 2048 over F₉₉₈₂₄₄₃₅₃. |
| Cyclic searches and transforms | Fixed-offset and all-offset sweeps, the two-extension sweep, the two-block candidate and the archived mixed/standard NTT checks reproduced their recorded correctness outcomes. The search domains are in the [cyclic data](data/phase3-cyclic-two-blocks-search.json). |
| Product-group construction and implementation | 1,398,096 signed coefficient vectors and 1,398,096 independent basis pairs for dimensions 2–10, with zero nonzero collisions. Dense group products and the seeded comparison with direct, rank and cyclic methods passed. Historical timing samples are machine-specific. |
| Equality and folding | Ten abelian isomorphism types of the prescribed orders in dimensions 2–4. Accepted unordered tuple counts 2, 4 and 16 in the predicted groups and zero in the others. In addition, 48 ordinary-product folding checks in characteristics 2, 3, 5 and 7, plus both separation examples. |

Reproduction commands and per-experiment bounds are in the [phase guide](README.md). The archived JSON preserves original timings and source digests. The public Python anchor wrappers share offline helpers with the preview tests, so their script digests differ from those stored in the archives. The historical four-anchor JSON lacks a `retain` field. The search bounds, tested dimensions, seeds, accepted counts, and independently checked SAT witness conditions are the comparison points.

## Formal verification and dependencies

The package was built in a fresh WSL2 Ubuntu 24.04 project with Lean 4.19.0 (release commit `6caaee842e94`) and Mathlib `c44e0c8ee63ca166450922a373c7409c5d26b00b`. The Linux Lean archive was checked against the SHA-256 recorded in [the audit data](data/lean-axioms.json). The [Lake manifest](lean/lake-manifest.json) pins Mathlib and its eight transitive packages. The replay from that manifest reproduced the build and audit with the manifest unchanged. It fetched 1,022 files into a fresh official Mathlib cache for imported proofs and built all three NextFFTlab modules from source. Rebuilding all of Mathlib from its source and checking the cited external circuit theorem are outside this run.

`lake env lean Audit.lean` checked the transitive dependencies of 23 declarations. It reported only `propext`, `Classical.choice`, and `Quot.sound` or a subset. No declaration reported `sorryAx`. The Phase 3 Lean sources have no proof placeholders or custom axiom declarations. The [theorem map](THEOREM_MAP.md) identifies paper-side arguments outside this build.

## Document artifact

The six-page PDF was generated from the included TeX using Tectonic 0.17.0+20260731 and reviewed as rendered page images. PDF metadata contains the title, project subject and generic tool information. The byline is pending confirmation.

PDF SHA-256: `05e01cb7dfcdd56a8e322068855c16aea8e1cbf1f604e543e8c627c4c846f5f0`.
