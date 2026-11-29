"""Check a fixed encoding with Z3 and the pinned NextFFTlab radix-2 NTT."""
import argparse
import json
import random
import statistics
import time
from pathlib import Path

from nextfft_lab.exact import P, convolution
from z3 import Int, Or, Solver, Sum, sat, unsat, get_version_string

from phase3_support import baseline, valid_shape
from verifier import counterexample


def z3_collision(weights, modulus=None):
    coeffs = [Int(f'd{i}') for i in range(len(weights))]
    solver = Solver()
    solver.set(timeout=10_000)
    solver.add(*(c >= -1 for c in coeffs), *(c <= 2 for c in coeffs))
    solver.add(Or(*(c != 0 for c in coeffs)))
    dot = Sum(*(c*w for c, w in zip(coeffs, weights)))
    solver.add(dot == 0 if modulus is None else dot % modulus == 0)
    outcome = solver.check()
    result = {'status': str(outcome), 'modulus': modulus}
    if outcome == sat:
        d = [solver.model()[c].as_long() for c in coeffs]
        result['coefficients'] = d
        result['dot'] = sum(c*w for c, w in zip(d, weights))
    elif outcome != unsat:
        result['reason'] = solver.reason_unknown()
    return result


def direct(f, g):
    result = [0] * len(f)
    for s in range(len(f)):
        a = s
        while True:
            result[s] += f[a]*g[s ^ a]
            if not a:
                break
            a = (a-1) & s
        result[s] %= P
    return result


def pack(weights, f, g):
    exponents = [sum(w for i, w in enumerate(weights) if s & (1 << i))
                 for s in range(len(f))]
    left, right = [0]*(sum(weights)+1), [0]*(sum(weights)+1)
    for i, e in enumerate(exponents):
        left[e], right[e] = f[i], g[i]
    product = convolution(left, right)
    return [product[e] for e in exponents]


def measure(weights, cases):
    times = []
    for f, g, expected in cases:
        start = time.perf_counter_ns()
        actual = pack(weights, f, g)
        times.append(time.perf_counter_ns() - start)
        if actual != expected:
            raise RuntimeError('NTT and direct convolution disagree')
    length = 2*sum(weights)+1
    return {'weights': weights, 'sum': sum(weights), 'linear_length': length,
            'ntt_length': 1 << (length-1).bit_length(), 'samples_ns': times,
            'median_ns': statistics.median(times)}


def verify(weights):
    oracle = counterexample(weights)
    z3 = z3_collision(weights)
    if oracle is not None or z3['status'] != 'unsat':
        raise RuntimeError(f'Encoding did not pass the fixed-weight checks: {oracle}, {z3}')
    rng = random.Random(61128)
    cases = []
    direct_times = []
    for _ in range(17):
        f, g = ([rng.randint(-2*P, 2*P) for _ in range(1 << len(weights))] for _ in range(2))
        start = time.perf_counter_ns()
        expected = direct(f, g)
        direct_times.append(time.perf_counter_ns() - start)
        cases.append((f, g, expected))
    return {'field': P, 'seed': 61128, 'basis_pairs': 4**len(weights), 'z3_version': get_version_string(),
            'linear_collision': z3, 'cyclic_1024_collision': z3_collision(weights, 1024),
            'candidate': measure(weights, cases), 'baseline': measure(baseline(len(weights)), cases),
            'direct_samples_ns': direct_times, 'direct_median_ns': statistics.median(direct_times)}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('weights', type=int, nargs=7)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    if not valid_shape(args.weights, 7):
        parser.error('expected seven distinct positive bounded integers')
    result = verify(sorted(args.weights))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open('x', encoding='utf-8') as output:
        json.dump(result, output, indent=2)
        output.write('\n')
    print(json.dumps(result))
