# Contribute to NextFFT Lab

NextFFT Lab is an independent, MIT-licensed research and verification project. It is not a production FFT library and does not claim to implement the general saving recursion. Reproduction, counterexamples, and clearly scoped negative results are welcome.

## First run and component reuse

Clone the public repository, then from its root run `python -m nextfft_lab.verify_components` using Python 3.10+. The ten named checks use only the standard library after cloning. For full development, follow [reproduction and dependencies](docs/REPRODUCIBILITY.md). Use the [construction map](docs/CONSTRUCTION_MAP.md) to locate source, tests, evidence and applicability. The [research protocol](docs/AGENT_RESEARCH_PROTOCOL.md) defines proof and measurement boundaries.

## Report a discrepancy

Open an issue containing:

- Exact revision, Python version, OS and dependency versions.
- Minimal reproducible input, arithmetic domain, expected output and observed output.
- The command used, including seed and sizes; an independent reference or a derivation if available.
- Whether this is a correctness, documentation, performance or resource-limit issue.

Keep private inputs, credentials and unrelated logs out of reports. If working on performance, compare equivalent output, precision, setup amortization, workload, and resources; include raw samples rather than only a speedup percentage.

## Reviewable pull requests

Use one focused change per PR with its motivation, source citation (where relevant), test commands and actual outcomes. Add a negative or boundary test for correctness changes. New mathematical claims must state assumptions and distinguish a proof from a bounded check. For a performance claim, include a matched baseline and reproducible data; negative results are valuable.

Run `python -m pytest -q -rs` with the documented extras and the exact first-run checks. If an optional test cannot run, state why rather than calling the suite green. See the [public CI workflow](.github/workflows/test.yml). Do not expand the research budget or release a candidate version without maintainer authorization.

## Useful starting points

- Verify the fixed binary layout against classical Walsh, without implying an asymptotic improvement: [recursion gate](docs/RECURSION_GATE.md).
- Reproduce a bounded exact geometric interpolation check and document an observed discrepancy: [construction map](docs/CONSTRUCTION_MAP.md).
- Improve reproduction instructions, issue reports, or the distinction between measured and open results.

The maintainer can use these issue reports to prioritize real external feedback. No adoption count, speedup, or formal proof is inferred from repository activity alone.
