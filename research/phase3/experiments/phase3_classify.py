"""Finite checks for equality in the additive subset-convolution packing bound."""
import argparse
import json
import random
from itertools import combinations, product
from math import isqrt
from pathlib import Path

from phase3_cyclic import basis_oracle, difference_set, exponents, two_blocks


def factors(order, divisor=1):
    if order % divisor == 0:
        yield (order,)
    for d in range(max(2, divisor), isqrt(order)+1, divisor):
        if order % (d*d) == 0:
            yield from ((d, *tail) for tail in factors(order//d, d))


def group_tables(shape):
    labels = list(product(*(range(m) for m in shape)))
    index = {x: i for i, x in enumerate(labels)}
    table = [[index[tuple((x+y) % m for x, y, m in zip(a, b, shape))] for b in labels]
             for a in labels]
    neg = [index[tuple(-x % m for x, m in zip(a, shape))] for a in labels]
    return table, neg


def subset_sums(weights, add):
    sums = [0]
    for w in weights:
        sums += [add[x][w] for x in sums]
    return sums


def chain_blocks(weights, add):
    prefix, blocks = 0, [set(subset_sums(weights, add))]
    for i, w in enumerate(weights):
        shift = add[prefix][add[w][w]]
        others = weights[:i]+weights[i+1:]
        blocks.append({add[shift][x] for x in subset_sums(others, add)})
        prefix = add[prefix][w]
    return blocks


def validate(weights, shape, add, neg):
    size, n = len(add), len(weights)
    sums = subset_sums(weights, add)
    inv = {x: mask for mask, x in enumerate(sums)}
    if len(inv) != 1 << n:
        raise RuntimeError('repeated output index')
    for a, x in enumerate(sums):
        for b, y in enumerate(sums):
            if inv.get(add[x][y]) != (None if a&b else a|b):
                raise RuntimeError('independent oracle disagrees')
    blocks = chain_blocks(weights, add)
    if sum(map(len, blocks)) != size or len(set().union(*blocks)) != size:
        raise RuntimeError('chain does not tile')
    for i in range(n-1):
        a, b = weights[i:i+2]
        prefix = subset_sums(weights[:i], add)[-1]
        others = [add[prefix][x] for x in subset_sums(weights[:i]+weights[i+2:], add)]
        unchanged = set().union(*(s for j, s in enumerate(blocks) if j not in (i+1,i+2)))
        shifted = weights[:i]+(b,a)+weights[i+2:]
        other_blocks = chain_blocks(shifted, add)
        common = {add[x][c] for x in others
                  for c in (add[add[a][a]][b], add[a][add[b][b]], add[add[a][a]][add[b][b]])}
        uncovered = set(range(size)) - (unchanged | common)
        if ({add[x][add[a][a]] for x in others} != uncovered
                or {add[x][add[b][b]] for x in others} != uncovered):
            raise RuntimeError('adjacent exchange disagrees')
        if set().union(*other_blocks) != set(range(size)):
            raise RuntimeError('exchanged chain does not tile')
        if add[a][a] != add[b][b]:
            raise RuntimeError('unequal doubles')
    deviations = tuple(add[w][neg[weights[0]]] for w in weights[1:])
    h = subset_sums(deviations, add)
    if len(set(h)) != 1 << (n-1):
        raise RuntimeError('dependent differences')
    power_a = 0
    for _ in range(n+2):
        power_a = add[power_a][weights[0]]
    if power_a != h[-1]:
        raise RuntimeError('wrong rank-period relation')
    if shape != (2,)*(n-2)+(2*(n+2),):
        raise RuntimeError('unexpected group at equality')


def scan(n):
    order = (n+2)*2**(n-1)
    report = []
    for shape in factors(order):
        add, neg = group_tables(shape)
        nodes = [0]*n
        examples = []
        count = 0

        def extend(prefix, differences, start):
            nonlocal count
            for w in range(start, order-n+len(prefix)+1):
                nodes[len(prefix)] += 1
                if w in differences or neg[w] in differences or neg[add[w][w]] in differences:
                    continue
                weights = prefix+(w,)
                if len(weights) == n:
                    count += 1
                    validate(weights, shape, add, neg)
                    if len(examples) < 3:
                        examples.append(weights)
                else:
                    shifts = (neg[w], w, add[w][w])
                    extended = differences | {add[x][k] for x in differences for k in shifts}
                    extend(weights, extended, w+1)

        extend((), {0}, 1)
        report.append({'n': n, 'order': order, 'invariant_factors': shape,
                       'nodes': nodes, 'valid_unordered': count, 'examples': examples})
    return report


def specialize():
    rng = random.Random(17206)
    rows = []
    for n in (2, 4, 7):
        weights, m = two_blocks(n)
        locations = exponents(weights, m)
        for p in (2, 3, 5, 7):
            for _ in range(4):
                f, g = ([rng.randrange(p) for _ in locations] for _ in range(2))
                # Multiply the packed sparse polynomials before reducing x^m to 1.
                linear = [0]*(2*m-1)
                for i, x in enumerate(locations):
                    for j, y in enumerate(locations):
                        linear[x+y] += f[i]*g[j]
                folded = [(linear[i]+(linear[i+m] if i+m < len(linear) else 0)) % p for i in range(m)]
                expect = [sum(f[a]*g[s^a] for a in range(s+1) if a&s==a) % p
                          for s in range(1 << n)]
                if [folded[x] for x in locations] != expect:
                    raise RuntimeError('folding disagrees with direct extraction')
            rows.append({'n': n, 'modulus': m, 'characteristic': p, 'cases': 4})
    return rows


def relation_examples():
    for m in range(32, 160):
        for weights in combinations(range(1, m), 4):
            center = next((w for w in weights if (4*w-sum(weights)) % m == 0), None)
            if center is not None and difference_set(weights, m) is not None:
                if basis_oracle(weights, m) is not None:
                    raise RuntimeError('separation example failed independent verification')
                return {'subset_valid_ums_invalid': {'modulus': m, 'weights': weights,
                         'coefficients': [3 if w == center else -1 for w in weights]},
                        'ums_valid_subset_invalid': {'modulus': 3, 'weights': [1,2],
                         'coefficients': [1,1]}}
    raise RuntimeError('No separating example in the checked domain')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    report = {'exhaustive': [row for n in (2,3,4) for row in scan(n)],
              'polynomial_fold': specialize(), 'strict_separation': relation_examples()}
    with args.output.open('x', encoding='utf-8') as output:
        json.dump(report, output, indent=2)
        output.write('\n')
    print([(r['n'], r['invariant_factors'], r['valid_unordered']) for r in report['exhaustive']])
    print(report['strict_separation'])
