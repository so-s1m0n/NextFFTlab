# Modular halving in the four-point binary query kernel

**Bounded implementation experiment, 2026-12-23.** This is a local arithmetic optimization of the existing fixed template, not a new Fourier algorithm or a resolution of the saving-recursion gate.

## Identity

Let P = 998244353 and let the four input values be a=(a0,a1,a2,a3). The ordinary-coordinate pair kernel in the existing binary construction is J/2 minus the opposite-corner permutation (J is the all-ones matrix). Its output is

    y[k] = (sum(a)/2 - a[k xor 3]) mod P.

For any odd modulus P, take s = sum(a) mod P in [0,P). If s is even, t=s//2; otherwise t=(s+P)//2. In both cases 2t=s (mod P), so t is the unique modular half. Computing t once and subtracting each opposite input gives the same kernel, including negative or unreduced inputs. This replaces eight literal integer multiplication operations in the previous four-point loop (two per output) with no multiplication, one integer halving, one parity-dependent addition at most, and five modular reductions (one sum, four outputs), rather than four reductions. These are source-level operation counts, not machine instructions or the paper's acyclic linear gate count.

As an independent oracle, directly evaluate the signed 4x4 matrix whose entry is -1/2 when both binary coordinates differ, and +1/2 otherwise. Check every basis vector, boundary cases, and 4096 seeded signed/unreduced blocks. Also check that applying the kernel twice restores the input modulo P. The signed matrix is orthogonal: if S is the opposite permutation, then S²=I, JS=SJ=J and J²=4J, hence (J/2-S)²=I.

## Matched experiment

Base revision: cf5de0a83461a0df993ef98908bdf969f246dc2f. Use 512 independent rows of length 256, seeded as in the archived compact benchmark, F_998244353, and the same compact plan and inputs for both old and new kernels. The old kernel in the reproduction script matches the prior loop. Each path is warmed once; seven randomized-order measurements follow, all checked exactly against classical Walsh–Hadamard. Report application time only (plan compilation, oracle and equality checks outside timed intervals).

Linux x86-64, AMD EPYC 7763, CPython 3.12.16; one algorithm thread, numerical-library thread environment set to 1; per-process virtual memory limit 1 GiB; no isolation from other host load or controlled CPU frequency. The combined benchmark process peak resident memory, including interpreter, inputs and reference, was 39,899,136 bytes; this is not separate per-variant memory.

| Path | Warm median (s) |
|---|---:|
| Compact template with original pair kernel | 0.945601 |
| Compact template with modular halving | 0.900309 |
| Classical WHT | 0.096910 |

This matched run shows a 4.79% lower median time for the compact template relative to the old kernel on this machine. The new template is still about 9.29 times slower than the classical WHT. The minimum and maximum new-kernel samples were about 0.884 and 1.004 seconds; individual samples overlap with the old-kernel range (about 0.935 to 1.167 seconds). No cross-platform speed claim is made. The [raw data](../results/pair-halving-linux-20261223.json) contain every sample.

The four-point loop runs 6144 pair calls × 64 four-point blocks in this fixed batch, eliminating 3,145,728 literal multiplications in that loop. Other row-mixing and routing multiplications remain. The axis-call count remains 12,288 (24 per independent row), so this optimization **does not satisfy the saving-recursion condition**. For A=8, W=512, strict saving at θ=1 requires σ≤4095; θ=3/4 requires σ≤2435. See [recursion gate](RECURSION_GATE.md). When the independent width is a power of two, padding can be exactly zero for a sufficient number of spectator digits, but it cannot reduce the current 24 calls per row.

The previous Windows data (7.718 s, 0.679 s, 0.0772 s) remain unchanged and are not compared as same-machine measurements with this Linux run. No additional paid compute was used.

## Reproduction

From the repository root with the research dependencies installed:

    python -m pip install -e '.[dev,research]'
    python -m pytest -q tests/test_pair_kernel_halving.py tests/test_binary_kernel.py tests/test_compact_template.py
    python -m pytest -q -rs
    OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 python scripts/bench_pair_halving.py pair-halving-local.json

Run under the existing research resource envelope and retain newly measured data separately from the archived JSON. The final local test run returned **285 passed** in 68.47 s with pinned Z3 (one pytest-plugin deprecation warning). The earlier 284-test archived result remains unchanged.

The hypothesis is independently testable; the asymptotic theorem and all-f recursive template remain open.
