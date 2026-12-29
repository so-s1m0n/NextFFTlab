# Portable exact component vectors

NextFFTlab is an independent reference and verification project. It is not a production replacement for FFTW or RustFFT. The November 24, 2026 [original manuscript](https://github.com/openai/math/blob/3344da59991ed94f9ba711217b29c1d760badfa6/preprints/The-logarithmic-exponent-of-finite-Fourier-transforms-November-24-2026/paper.pdf) concerns binary linear-gate bounds (and formal polynomial products); finite-size examples do not prove its full asymptotic or wall-time claims.

## Data contract (v1)

[Exact vectors](../fixtures/exact-vectors-v1.json) are small, immutable, independently formula-generated known answers. Each field declares its modulus, multiplicative generator, and cases. All field elements, roots, ratios, and moduli are **canonical nonnegative decimal strings**; this avoids losing precision in JSON parsers using IEEE-754 numbers. Parse these as exact integers. Each case has a globally unique ID, operation, input, expected output and operation-specific parameters. Natural array order is used throughout. The two fields are not interchangeable.

| Operation | Convention |
|---|---|
| cyclic_dft | Positive power of the explicit primitive root w: output[k] = sum(input[j] w^(jk)). Inverse uses w^-1 and 1/n. |
| walsh | Natural binary order, character (-1)^popcount(j & k), normalized inverse. Not the cyclic DFT. |
| superset | Output[k] sums input[j] for j containing all bits of k; inverse uses alternating parity. |
| polynomial_product | Ordinary linear coefficient convolution, ascending degree, rhs supplies second input. |
| geometric | Evaluate coefficients at distinct nodes q^k (ratio); inverse recovers coefficients, not a cyclic inverse. |

There are 23 cases over F_998244353 and 23 over Goldilocks (2^64 - 2^32 + 1), including values near the field modulus and inverse cases. The direct definitions use Python integer arithmetic rather than the tested fast algorithms. Verify the dataset from the repository root:

```sh
python -m nextfft_lab.interop --check fixtures/exact-vectors-v1.json
python -m nextfft_lab.interop --write /path/to/new-vectors.json
```

The checker rejects fixture mutations (including omitted or duplicate cases, incorrect roots and noncanonical JSON-number encodings). It runs all 23 cases for the current NextFFTlab implementation and marks Goldilocks reference-only. The generator refuses to overwrite an existing file.

## Cross-library reproduction with log-fft

[Gilfeather/log-fft](https://github.com/Gilfeather/log-fft/tree/f56ec9ab775c68097c9224cba43a6804035913f0) v0.1.3 is a separate MIT/Apache-2.0 Rust implementation over Goldilocks. It uses the same positive canonical root convention and provides a direct implementation path; it does not claim the full saving recursion. Use a disposable checkout with the pinned revision and the existing Rust toolchain. These commands do not install a compiler or dependencies.

```sh
git clone https://github.com/Gilfeather/log-fft.git ../log-fft-interop
git -C ../log-fft-interop checkout --detach f56ec9ab775c68097c9224cba43a6804035913f0
python -m nextfft_lab.interop --emit-log-fft ../log-fft-interop/examples/nextfft_exchange.rs
cd ../log-fft-interop
cargo run --locked --offline --example nextfft_exchange
```

The adapter checks only the 11 compatible DFT, polynomial and geometric cases. It does not compare incompatible binary WHT/subset APIs or timings. A Windows run with Rust/Cargo 1.86.0 matched all 11 on 2026-12-30 JST; no external dependencies were installed. This is a maintainer-side cross-library test, not a claim that log-fft uses NextFFTlab.

## Documented downstream use

- [Fourier Circuit Lab reproducibility guide](https://github.com/postcraft7/fourier-circuit-lab/blob/fd8777d902cef5e3acb3937880ff6c7acea84dbd/REPRODUCE.md) pins NextFFTlab [v0.2.0](https://github.com/so-s1m0n/NextFFTlab/releases/tag/v0.2.0), commit cf5de0a83461a0df993ef98908bdf969f246dc2f. Its [third-party notices](https://github.com/postcraft7/fourier-circuit-lab/blob/fd8777d902cef5e3acb3937880ff6c7acea84dbd/THIRD_PARTY_NOTICES.md) reference the Python algorithms and outputs for its fixed-size reproduction.
- [Archived downstream Python test output](https://github.com/postcraft7/fourier-circuit-lab/blob/fd8777d902cef5e3acb3937880ff6c7acea84dbd/results/raw/python-tests.txt) reports 284 passing tests; this is the downstream repository's recorded run, not the current NextFFTlab suite.
- No affiliation with or endorsement by OpenAI is claimed here. Cite the original theorem, reference implementation, and measurements separately. Direct downstream use is documented; broader adoption is not established.

### Rechecking the downstream archived fixture

The pinned downstream repository also contains a 512-row, length-256 exact WHT fixture (4 blocks of 128 rows). On 2026-12-30 JST, the current NextFFTlab compact square template and the ordinary Walsh implementation both matched **all 131,072 coefficients** of that external archive. This is a local read-only reproduction of public data, not a new third-party endorsement or a speed comparison.

- [Input bytes](https://github.com/postcraft7/fourier-circuit-lab/blob/fd8777d902cef5e3acb3937880ff6c7acea84dbd/results/raw/python-input.u32le): SHA-256 `c0a172d86bab16265f0fe92e32d55a006de788d0bb71dc177950cb8390ef81ad`
- [Expected output bytes](https://github.com/postcraft7/fourier-circuit-lab/blob/fd8777d902cef5e3acb3937880ff6c7acea84dbd/results/raw/python-output.u32le): SHA-256 `ce35435a0a4b7dcbfaf418ac965607678000d12e903d0fa3e0d64a876673c574`

Download the two raw files from those pinned paths into a separate directory, confirm the digests, and run the following in the NextFFTlab checkout (replace `fixture_dir` with your local folder). Each file is exactly 524,288 bytes, little-endian uint32, and all values are canonical representatives modulo 998244353. The archive is not redistributed here.

```python
from pathlib import Path
import hashlib
import struct
from nextfft_lab.exact import P
from nextfft_lab.walsh import walsh
from nextfft_lab.compact_template import compile_compact_square_template

fixture_dir = Path("../downstream-fixture")
def load(name, expected_hash):
    path = fixture_dir / name
    if path.stat().st_size != 524288:
        raise ValueError("wrong fixture size")
    raw = path.read_bytes()
    if hashlib.sha256(raw).hexdigest() != expected_hash:
        raise ValueError("fixture hash mismatch")
    values = struct.unpack("<131072I", raw)
    if any(x >= P for x in values):
        raise ValueError("noncanonical field value")
    return values

x = load("python-input.u32le", "c0a172d86bab16265f0fe92e32d55a006de788d0bb71dc177950cb8390ef81ad")
y = load("python-output.u32le", "ce35435a0a4b7dcbfaf418ac965607678000d12e903d0fa3e0d64a876673c574")
rows = [list(x[i:i+256]) for i in range(0, len(x), 256)]
blocks = [rows[i:i+128] for i in range(0, 512, 128)]
actual = compile_compact_square_template().apply(blocks)
flat = tuple(v for block in actual for row in block for v in row)
reference = tuple(v for row in rows for v in walsh(row))
if flat != y or reference != y:
    raise AssertionError("downstream WHT fixture differs")
print("131072 coefficients match")
```

For future evidence, report the exact fixture version and commit, language and compiler, arithmetic domain, operation and case ID, actual result, and any unsupported cases. A pass is evidence of bounded exact compatibility, not large-scale correctness, a formal proof, speed or security properties.
