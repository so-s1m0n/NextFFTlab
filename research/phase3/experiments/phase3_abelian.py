"""Exact direct extraction in a cyclic group times a binary vector space."""
import argparse
import json
import random
import statistics
import time
from functools import lru_cache
from itertools import product
from math import isqrt
from pathlib import Path

from phase3_cyclic import even_extension, original

PRIME, GENERATOR = 3548161, 17


def construction(n):
    if n < 2:
        raise ValueError('expected n >= 2')
    width = 1 << (n-2)
    return 2*(n+2), width, [(1, 0), *((1, 1 << i) for i in range(n-2)), (n+3, width-1)]


def verify_coefficients(m, weights):
    checked = 0
    for coeffs in product((-1, 0, 1, 2), repeat=len(weights)):
        checked += 1
        x = sum(d*w for d, (w, _) in zip(coeffs, weights)) % m
        if x or not any(coeffs):
            continue
        y = 0
        for d, (_, mask) in zip(coeffs, weights):
            if d & 1:
                y ^= mask
        if not y:
            return checked, list(coeffs)
    return checked, None


def coordinates(m, weights):
    points = [(0, 0)]
    for x, y in weights:
        points += [((a+x) % m, b ^ y) for a, b in points]
    return points


def verify_basis(m, points):
    inv = {point: mask for mask, point in enumerate(points)}
    if len(inv) != len(points):
        raise ValueError('a subset sum is repeated')
    for a, (x, u) in enumerate(points):
        for b, (y, v) in enumerate(points):
            if inv.get(((x+y) % m, u ^ v)) != (None if a & b else a | b):
                raise ValueError(f'wrong coefficient for basis pair {a}, {b}')
    return len(points)**2


@lru_cache
def ntt_plan(length, p, generator, inverse):
    if length == 1:
        return list
    if (p-1) % length:
        raise ValueError(f'length {length} does not divide p-1')
    radix = next((i for i in range(2, isqrt(length)+1) if length % i == 0), length)
    q = length // radix
    child = ntt_plan(q, p, generator, inverse)
    root = pow(generator, (p-1)//length, p)
    if inverse:
        root = pow(root, -1, p)
    twiddles = [tuple(pow(root, j*k, p) for j in range(radix)) for k in range(length)]
    if radix == 2:
        def transform(values):
            a, b = child(values[::2]), child(values[1::2])
            odd = [x*w[1] % p for x, w in zip(b, twiddles)]
            return ([(x+y) % p for x, y in zip(a, odd)]
                    + [(x-y) % p for x, y in zip(a, odd)])
    else:
        def transform(values):
            rows = [child(values[j::radix]) for j in range(radix)]
            return [sum(w*row[k % q] for w, row in zip(weights, rows)) % p
                    for k, weights in enumerate(twiddles)]
    return transform


def walsh_in_place(row, p):
    half = 1
    while half < len(row):
        for start in range(0, len(row), 2*half):
            for k in range(start, start+half):
                a, b = row[k], row[k+half]
                row[k], row[k+half] = (a+b) % p, (a-b) % p
        half *= 2


def product_transform(rows, p, inverse=False):
    """Apply the product DFT, using the input rows as Walsh workspace."""
    m, width = len(rows), len(rows[0])
    for row in rows:
        walsh_in_place(row, p)
    plan = ntt_plan(m, p, GENERATOR, inverse)
    cols = [plan(col) for col in zip(*rows)]
    factor = pow(m*width, -1, p) if inverse else 1
    return [[x*factor % p for x in row] for row in zip(*cols)]


def group_convolve(f, g, n, p=PRIME):
    if p != PRIME or len(f) != 1 << n or len(g) != 1 << n:
        raise ValueError('expected two 2^n-entry inputs over the configured prime')
    m, width, weights = construction(n)
    points = coordinates(m, weights)
    left, right = [[0]*width for _ in range(m)], [[0]*width for _ in range(m)]
    for i, (x, y) in enumerate(points):
        left[x][y], right[x][y] = f[i] % p, g[i] % p
    a, b = product_transform(left, p), product_transform(right, p)
    for a_row, b_row in zip(a, b):
        for j, value in enumerate(b_row):
            a_row[j] = a_row[j]*value % p
    out = product_transform(a, p, inverse=True)
    return [out[x][y] for x, y in points]


def cyclic_convolve(f, g, weights, m, p):
    points = [x for x, _ in coordinates(m, [(w, 0) for w in weights])]
    left, right = [0]*m, [0]*m
    for i, x in enumerate(points):
        left[x], right[x] = f[i] % p, g[i] % p
    transform = ntt_plan(m, p, GENERATOR, False)
    values = [a*b % p for a, b in zip(transform(left), transform(right))]
    out = ntt_plan(m, p, GENERATOR, True)(values)
    m_inv = pow(m, -1, p)
    return [out[x]*m_inv % p for x in points]


def direct(f, g, p):
    result = []
    for s in range(len(f)):
        a = s
        total = f[0]*g[s]
        while a:
            total += f[a]*g[s ^ a]
            a = (a-1) & s
        result.append(total % p)
    return result


def ranked(f, g, n, p):
    size = len(f)
    ranks = [i.bit_count() for i in range(size)]
    a, b = [[0]*size for _ in range(n+1)], [[0]*size for _ in range(n+1)]
    for i, rank in enumerate(ranks):
        a[rank][i], b[rank][i] = f[i] % p, g[i] % p

    def transform(table, sign):
        for row in table:
            for half in (1 << bit for bit in range(n)):
                for start in range(half, size, 2*half):
                    for i in range(start, start+half):
                        row[i] = (row[i] + sign*row[i-half]) % p

    transform(a, 1)
    transform(b, 1)
    c = [[sum(a[j][i]*b[k-j][i] for j in range(k+1)) % p for i in range(size)]
         for k in range(n+1)]
    transform(c, -1)
    return [c[rank][i] for i, rank in enumerate(ranks)]


def verify_all():
    results = []
    for n in range(2, 11):
        m, width, weights = construction(n)
        checked, witness = verify_coefficients(m, weights)
        if checked != 4**n or witness is not None:
            raise ValueError(f'coefficient collision for n={n}: {witness}')
        pairs = verify_basis(m, coordinates(m, weights))
        results.append({'n': n, 'cyclic': m, 'binary_width': width, 'order': m*width,
                        'coefficients': checked, 'basis_pairs': pairs})
    return results


def check_dense_group_product():
    """Use the group law directly on independent dense inputs."""
    checks = []
    p = PRIME
    rng = random.Random(1926)
    for n in range(2, 6):
        m, width, _ = construction(n)
        f, g = ([[rng.randrange(p) for _ in range(width)] for _ in range(m)] for _ in range(2))
        expected = [[0]*width for _ in range(m)]
        for a in range(m):
            for b in range(m):
                row = expected[(a+b) % m]
                for u in range(width):
                    for v in range(width):
                        row[u ^ v] += f[a][u]*g[b][v]
        a, b = product_transform(f, p), product_transform(g, p)
        transformed = [[x*y % p for x, y in zip(a_row, b_row)] for a_row, b_row in zip(a, b)]
        recovered = product_transform(transformed, p, inverse=True)
        if recovered != [[x % p for x in row] for row in expected]:
            raise ValueError(f'dense group product mismatch for n={n}')
        checks.append({'n': n, 'group_order': m*width, 'pairs': (m*width)**2})
    return checks


def compare(ns, cases, seed):
    if any(PRIME % x == 0 for x in range(2, isqrt(PRIME)+1)):
        raise RuntimeError('configured field size is composite')
    if any(pow(GENERATOR, (PRIME-1)//q, PRIME) == 1 for q in (2, 3, 5, 7, 11)):
        raise RuntimeError('configured generator has smaller order')
    dense_checks = check_dense_group_product()
    rng = random.Random(seed)
    results = []
    for n in ns:
        p, size = PRIME, 1 << n
        specs = [
            ('direct', None, lambda f, g: direct(f, g, p)),
            ('rank', None, lambda f, g: ranked(f, g, n, p)),
            ('abelian', (n+2)*size//2, lambda f, g: group_convolve(f, g, n, p)),
        ]
        weights, length = original(n)
        specs.append(('cyclic-original', length, lambda f, g: cyclic_convolve(f, g, weights, length, p)))
        if n == 7:
            shorter, modulus = even_extension(n)
            specs.append(('cyclic-896', modulus, lambda f, g: cyclic_convolve(f, g, shorter, modulus, p)))
        samples = [[] for _ in specs]
        for trial in range(cases+1):
            f, g = ([rng.randrange(-p, p) for _ in range(size)] for _ in range(2))
            expected = direct(f, g, p)
            for index in ((trial+i) % len(specs) for i in range(len(specs))):
                started = time.perf_counter_ns()
                answer = specs[index][2](f, g)
                elapsed = time.perf_counter_ns() - started
                if expected != answer:
                    raise ValueError(f'{specs[index][0]} mismatch n={n}, trial={trial}')
                if trial:
                    samples[index].append(elapsed)
        results.append({'n': n, 'methods': [
            {'name': name, 'slots': slots, 'samples_ns': samples[i],
             'median_ns': statistics.median(samples[i])}
            for i, (name, slots, _) in enumerate(specs)]})
    return {'prime': PRIME, 'generator': GENERATOR, 'seed': seed, 'cases': cases,
            'warmups_per_n': 1, 'dense_group_checks': dense_checks, 'results': results}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode', choices=['verify', 'benchmark'])
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    report = verify_all() if args.mode == 'verify' else compare((5, 6, 7, 8, 10), 12, 81628)
    with args.output.open('x', encoding='utf-8') as file:
        json.dump(report, file, indent=2)
        file.write('\n')
    if args.mode == 'verify':
        print('coefficients:', sum(row['coefficients'] for row in report),
              'basis pairs:', sum(row['basis_pairs'] for row in report))
    else:
        print([(row['n'], [(m['name'], round(m['median_ns']/1e6, 3)) for m in row['methods']])
               for row in report['results']])
