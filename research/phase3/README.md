# Optimal Additive Encodings for Subset Convolution

NextFFTlab Phase 3, v0.3.0 Research Preview candidate. The candidate concerns the minimum host order for one group-algebra product using the same additive encoding for both inputs and direct output extraction.

- [Paper PDF](paper/PHASE3-PAPER.pdf) and [LaTeX source](paper/PHASE3-PAPER.tex)
- [Theorem-to-Lean map](THEOREM_MAP.md) and [formal source](lean)
- [Prior-work comparison, attribution, license and citation](SOURCES.md)
- [Verification record](VERIFICATION.md), [experiment sources](experiments) and [archived numerical data](data)

## Python and deterministic experiments

Run the following from the repository root with Python 3.10 or newer and a C++20 compiler. Commands use a POSIX shell. The Python commands also work in PowerShell after activating a Windows virtual environment. The Python project pins Z3 in the research extra. The regression suite exercises the existing NTT and separate Phase 3 checks.

~~~sh
python -m venv .venv
. .venv/bin/activate
python -m pip install -e '.[dev,research]'
python -m pytest -q -rs
python -m nextfft_lab.bench --max-power 7 --repeats 2

e=research/phase3/experiments
o=build/phase3-recheck
mkdir -p "$o"
python "$e/phase3.py" --output "$o/phase3-prefix.json"
python "$e/phase3_neighbors.py" --retain 4 --bound 689 --output "$o/phase3-four-anchors.json"
python "$e/phase3_neighbors.py" --retain 3 --bound 667 --output "$o/phase3-three-anchors.json"
g++ -O3 -std=c++20 -Wall -Wextra -pedantic "$e/phase3_search.cpp" -o "$o/phase3-search"
"$o/phase3-search" 667 2 > "$o/phase3-two-anchors.json"
"$o/phase3-search" 663 0 > "$o/phase3-global.json"
"$o/phase3-search" 664 0 > "$o/phase3-optimum-confirmation.json"
python "$e/phase3_verify.py" 8 12 14 15 97 178 340 --output "$o/phase3-optimal-ntt.json"
python "$e/phase3_verify.py" 4 6 7 49 90 172 336 --output "$o/phase3-cooptimum-ntt.json"
python "$e/phase3_cyclic.py" --output "$o/phase3-cyclic-two-blocks-search.json"
python "$e/phase3_cyclic_ntt.py" --output "$o/phase3-cyclic-two-blocks-ntt.json"
python "$e/phase3_abelian.py" verify --output "$o/phase3-abelian-coefficients.json"
python "$e/phase3_abelian.py" benchmark --output "$o/phase3-abelian-benchmark-final.json"
python "$e/phase3_classify.py" --output "$o/phase3-classification-final.json"
~~~

Use a fresh output directory on each rerun. Finished scripts work offline with their installed dependencies. The two global C++ commands enumerate all sorted positive seven-tuples within the respective total bounds, using safe prefix pruning. The anchor scans restrict tuples to historical seed subsets and can count the same complete tuple in different anchor groups. The finite domains and seeds for the cyclic, product-group and equality checks are in the sources and JSON. Compare counts, statuses, witnesses and transform dimensions across runs. Timing fields and the source hashes recorded by the two repackaged Python scans can differ. Z3 can return different valid witnesses to the same satisfiable constraints.

## Clean Lean build

Use an empty project build directory and a fresh Mathlib cache. Lean is selected by [lean-toolchain](lean/lean-toolchain), Mathlib by [lakefile.toml](lean/lakefile.toml), and the transitive package revisions by [lake-manifest.json](lean/lake-manifest.json). This reproduction path uses the official Mathlib cache for external `.olean` dependencies and compiles the preview's own sources.

~~~sh
# From the repository root, after installing elan or the pinned Lean binary.
src="$PWD/research/phase3/lean"
clean="$(mktemp -d)"
cp "$src"/*.lean "$src"/lean-toolchain "$src"/lakefile.toml "$src"/lake-manifest.json "$clean"
cd "$clean"
unset LEAN_PATH LEAN_SRC_PATH
export MATHLIB_CACHE_DIR="$clean/cache"
lean --version
lake exe cache get \
  Mathlib.GroupTheory.QuotientGroup.Finite Mathlib.GroupTheory.OrderOfElement \
  Mathlib.Data.ZMod.Basic Mathlib.Data.Finset.Powerset \
  Mathlib.Algebra.BigOperators.Fin Mathlib.Tactic.Abel
lake build
lake env lean Audit.lean
git -C .lake/packages/mathlib rev-parse HEAD
git diff --no-index "$src/lake-manifest.json" lake-manifest.json
~~~

The checked declarations should depend only on Lean's standard `propext`, `Classical.choice`, and `Quot.sound`, or on a subset. See the theorem map for statements outside the formal development.

## Paper build

From the repository root, with Tectonic installed, run:

~~~sh
mkdir -p build/phase3-paper
tectonic --outdir build/phase3-paper research/phase3/paper/PHASE3-PAPER.tex
~~~

The TeX dependencies are the standard article class, Geometry, AMS math packages and Hyperref. Tectonic may fetch its TeX bundle on first use. The included PDF is the candidate artifact. TeX bundle versions and PDF timestamps can affect the byte hash of a rebuild.
