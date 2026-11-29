"""Independent basis-pair oracle for direct subset-convolution extraction."""
from itertools import product


def counterexample(weights):
    n = len(weights)
    sums = [sum(w for i, w in enumerate(weights) if mask & (1 << i))
            for mask in range(1 << n)]
    lookup = {}
    for mask, exponent in enumerate(sums):
        if exponent in lookup:
            return {'kind': 'duplicate-subset', 'masks': [lookup[exponent], mask],
                    'exponent': exponent}
        lookup[exponent] = mask
    for a, b in product(range(len(sums)), repeat=2):
        exponent = sums[a] + sums[b]
        if a & b and exponent in lookup:
            return {'kind': 'overlap-contamination', 'a': a, 'b': b,
                    'target': lookup[exponent], 'exponent': exponent}
    return None
