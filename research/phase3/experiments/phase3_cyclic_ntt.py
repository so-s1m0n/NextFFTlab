"""Reproduce cyclic subset convolution with the pinned NextFFTlab kernels."""
import argparse
import json
import random
import statistics
import time
from pathlib import Path

from nextfft_lab.exact import P, bluestein, direct as direct_ntt, radix2

from phase3_cyclic import basis_oracle, even_extension, exponents, original, two_blocks
from phase3_verify import direct, pack, z3_collision


def mixed_896(values, inverse=False):
    """Good–Thomas permutation with the existing 128- and 7-point kernels."""
    if len(values) != 896:
        raise ValueError('expected length 896')
    a, b = 128, 7
    inv_b, inv_a = pow(b, -1, a), pow(a, -1, b)
    rows = []
    for j in range(b):
        row = [values[(i * b * inv_b + j * a * inv_a) % (a*b)] for i in range(a)]
        rows.append(radix2(row, inverse=inverse))
    cols = [direct_ntt([row[i] for row in rows], inverse=inverse) for i in range(a)]
    return [cols[k * inv_b % a][k * inv_a % b] for k in range(a*b)]


def cyclic(weights, modulus, transform, f, g):
    residues = exponents(weights, modulus)
    left, right = [0] * modulus, [0] * modulus
    for i, e in enumerate(residues):
        left[e], right[e] = f[i], g[i]
    transformed = [x*y % P for x, y in zip(transform(left), transform(right))]
    values = transform(transformed, inverse=True)
    return [values[e] for e in residues]


def compare():
    n, seed = 7, 271728
    first, m1 = original(n)
    short, m2 = two_blocks(n)
    even, m3 = even_extension(n)
    certs = []
    for weights, m in [(first, m1), (short, m2), (even, m3)]:
        cert = z3_collision(weights, m)
        if cert['status'] != 'unsat' or basis_oracle(weights, m) is not None:
            raise RuntimeError(f'Cyclic verification failed for {m}: {cert}')
        certs.append({'weights': weights, 'modulus': m, 'z3': cert, 'basis_pairs': 4**n})

    previous = [4, 6, 7, 49, 90, 172, 336]
    methods = [
        ('cyclic-1024-radix2', 1024, lambda f, g: cyclic(first, m1, radix2, f, g)),
        ('cyclic-896-mixed', 896, lambda f, g: cyclic(even, m3, mixed_896, f, g)),
        ('cyclic-896-bluestein', 896, lambda f, g: cyclic(even, m3, bluestein, f, g)),
        ('linear-2048', 2048, lambda f, g: pack(previous, f, g)),
        ('direct', None, direct),
    ]
    rng = random.Random(seed)
    timings = [[] for _ in methods]
    for trial in range(21):
        f, g = ([rng.randint(-2*P, 2*P) for _ in range(1 << n)] for _ in range(2))
        expected = direct(f, g)
        # Rotate method order per input. Trial zero warms all backends.
        for i in [(trial+j) % len(methods) for j in range(len(methods))]:
            label, _, method = methods[i]
            started = time.perf_counter_ns()
            actual = method(f, g)
            elapsed = time.perf_counter_ns() - started
            if actual != expected:
                raise RuntimeError(f'{label} disagrees with direct at trial {trial}')
            if trial:
                timings[i].append(elapsed)
    return {'n': n, 'seed': seed, 'cases': 20, 'warmup': 1, 'field': P,
            'certificates': certs, 'supported_between_bound_and_1024':
                [m for m in range(576, 1025) if (P-1) % m == 0],
            'methods': [{'name': label, 'length': m, 'samples_ns': samples,
                         'median_ns': statistics.median(samples)}
                        for (label, m, _), samples in zip(methods, timings)]}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    report = compare()
    with args.output.open('x', encoding='utf-8') as output:
        json.dump(report, output, indent=2)
        output.write('\n')
    print([(row['name'], row['median_ns']) for row in report['methods']])
