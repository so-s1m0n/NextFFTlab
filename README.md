# NextFFT Lab

**v0.2.0 Research Preview and ongoing research** · [日本語](README.ja.md)

An independent study of the November 24, 2026 preprint *The logarithmic exponent of finite Fourier transforms*. Phase 2 verifies executable components beyond Walsh–Hadamard and records their applicability, costs and remaining proof obligations. The project is independent of OpenAI. [Pinned manuscript](https://github.com/openai/math/blob/3344da59991ed94f9ba711217b29c1d760badfa6/preprints/The-logarithmic-exponent-of-finite-Fourier-transforms-November-24-2026/paper.pdf)

## Research Vision

The ambition of NextFFT Lab is to turn advances in mathematical theory into measurable improvements in real-world computation. If practical speedups can be achieved, faster Fourier transforms could open new possibilities in efficient AI inference, post-quantum cryptography, and combinatorial optimization.

My long-term goal is to help make powerful computation more accessible, enabling researchers and developers to solve larger problems with fewer resources. By sharing reproducible experiments, including negative results, I hope to contribute to a future where mathematical discoveries translate into tangible benefits for society.

Start with the [Phase 2 report](docs/PHASE2_REPORT.md), [construction map and executable examples](docs/CONSTRUCTION_MAP.md), or [reproduction guide](docs/REPRODUCIBILITY.md). Published research snapshots: [v0.1.0](https://github.com/so-s1m0n/NextFFTlab/releases/tag/v0.1.0) and [v0.2.0](https://github.com/so-s1m0n/NextFFTlab/releases/tag/v0.2.0) (a prerelease, November 27, 2026). Main now includes post-release research and reproducibility changes; historical reports retain their original candidate status.

## First-phase WHT results

- **Exact fixed template.** The binary matrix pencil, bounded Hermite repair and shared routing were checked over F₉₉₈₂₄₄₃₅₃. A zero-exception template agreed exactly with classical Walsh–Hadamard on 512 independent length-256 inputs. Repair with nonzero exceptions was tested separately on a toy window.
- **Measured optimization.** Sparse routing and a degree-sized pencil reduced the fixed Python template from 7.718 s to 0.679 s on the same batch. Classical Walsh took 0.0772 s in that comparison. The optimized template still required 24 axis calls per row for eight axes, above the threshold required for recursion.
- **Circuit search.** The bounded H8 and H16 search retained the published comparison points: 19 binary linear gates and 20 scaled arithmetic operations at H8, and 56 scaled arithmetic operations at H16. Witnesses were checked on all basis vectors over the rationals and the finite field. Gate counts, arithmetic counts and scale restoration are reported separately.
- **Open scope.** A saving recursive template, general-length reproduction and local validation of the upstream Lean formalization remain open.

The [first-phase report](docs/FINAL_REPORT.md) separates published results, lab measurements and bounded negative results.

## Phase 2: general-length NTT, FFT and applications

[General-length research](docs/GENERAL_LENGTH_RESEARCH.md) records occupied-fiber borrowing, Bostan–Schost interpolation, bounded multi-axis and polynomial packing over small extension fields, and the numerical limits of the tested complex128 factorization. The general-length theorem and saving recursive construction remain open. [Research protocol](docs/AGENT_RESEARCH_PROTOCOL.md)

The characteristic-zero follow-up verifies the prime-five split and width-four deformation over Q(i). The measured split multiplication was about seven times slower than direct schoolbook in the paper-derived quotient at the tested jet orders. [Prime-five results and reproduction](docs/PRIME5_DEFORMATION_A3.md)

- [Construction map](docs/CONSTRUCTION_MAP.md) connects the paper's dependencies to executable examples, raw data and remaining gaps.
- [Lean audit](docs/LEAN_FOURIER_AUDIT.md) records the theorem correspondence and the local build blocker.
- [Saving recursion](docs/RECURSION_GATE.md) gives the exact call and padding requirements. [Shear and subset applications](docs/SHEAR_WORD.md) explains which costs a saving Walsh backend could reduce.

## Try the exact components in under a minute

From a checkout of this repository, Python 3.10+ is enough for these bounded checks; no package installation, credentials, or network calls are needed after cloning.

```sh
git clone https://github.com/so-s1m0n/NextFFTlab.git
cd NextFFTlab
python -m nextfft_lab.verify_components
```

The command compares cyclic NTT, Walsh, polynomial convolution, geometric evaluation/interpolation, and the superset shear against small exact independent references. It reports ten named checks and fails on a mismatch. This is a quick correctness demonstration, not a benchmark or proof of the paper's general theorem.

Want to reuse a component, reproduce a result, or report a discrepancy? See [the contributor guide](CONTRIBUTING.md) and the [reproduction guide](docs/REPRODUCIBILITY.md).

For optional AI-assisted, one-case numerical mismatch diagnostics ($5), see [the pilot details](https://github.com/so-s1m0n/NextFFTlab/issues/9). Ordinary OSS bug reports remain free.

## Use the reference data in another language

[Portable exact vectors (JSON)](fixtures/exact-vectors-v1.json) cover two finite fields and 46 named cases for transforms, polynomial products, geometric interpolation and subset sums. [Interoperability and external reproduction](docs/INTEROP.md) specifies indexing, roots, encodings, provenance and the Rust comparison. The local implementation is checked on its own field; Goldilocks is a separate reference dataset.

The independent [Fourier Circuit Lab](https://github.com/postcraft7/fourier-circuit-lab/blob/fd8777d902cef5e3acb3937880ff6c7acea84dbd/REPRODUCE.md) identifies NextFFTlab v0.2.0 as an implementation reference, including a pinned Python reproduction. This is documented downstream use, not a claim of widespread adoption or a faster general transform.

## Run the tests

Python 3.10 or newer. Run the commands from a virtual environment in the repository root.

```sh
python -m pip install -e '.[dev,research]'
python -m pytest -q
python -m nextfft_lab.bench --max-power 7 --repeats 2
```

The `research` extra pins `z3-solver==4.15.4.0`. The standard suite can use `.[dev]` alone, which skips the single Z3 regression when Z3 is unavailable. The `research-z3` CI job installs the solver and requires that regression to run and pass.

## Reproduce the evidence

- [Dependencies, commands and raw-data index](docs/REPRODUCIBILITY.md)
- [Implementation roadmap and source mapping](docs/ROADMAP.md)
- [Optimization evidence](docs/OPTIMIZATION.md) and [published-record search](docs/RECORD_SEARCH.md)

The classical cyclic DFT/NTT baselines and the binary Walsh transform are separate workloads. The complex NumPy/SciPy benchmarks use a separate arithmetic domain.

## License

NextFFTlab's original code and documentation are [MIT licensed](LICENSE). The two circuit data files derived from Jacob Sussman's H8 work are covered by the [third-party notice](results/record-circuits/NOTICE.md) and [Apache-2.0 license](results/record-circuits/LICENSE-APACHE-2.0.txt).
