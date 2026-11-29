"""Independent modular oracle and bounded search for cyclic subset embeddings."""
import argparse
import json
from pathlib import Path


def original(n):
    q = 1 << n
    return [q - (1 << i) for i in range(n)], (n + 1) * q


def improved(n):
    """Keep n-1 binary coordinates and put the final weight in the kernel."""
    low, _ = original(n - 1)
    q = 1 << (n - 1)
    return low + [(n + 1) * q], (2 * n + 1) * q


def shifted_original(n):
    weights, _ = original(n)
    return weights, n * (1 << n) + 1


def short_extension(n):
    low, _ = original(n - 1)
    q = 1 << (n - 1)
    return low + [n * q + 1], (2 * n - 1) * q + 2


def even_extension(n):
    if n < 2:
        raise ValueError('even extension requires n >= 2')
    low, _ = original(n - 1)
    q = 1 << (n - 1)
    return low + [(n + 1) * q - 1], 2 * n * q


def two_blocks(n, k=None):
    """Join two binary expansions through an equal incoming carry."""
    if k is None:
        k = n // 2
    r = n - k
    q, radix = 1 << k, 1 << r
    step = (n - 1) * q + 1
    low, _ = original(k)
    return low + [q + step * (1 << j) for j in range(r)], q + step * radix


def exponents(weights, modulus):
    return [sum(w for i, w in enumerate(weights) if mask & (1 << i)) % modulus
            for mask in range(1 << len(weights))]


def basis_oracle(weights, modulus):
    residues = exponents(weights, modulus)
    outputs = {}
    for mask, residue in enumerate(residues):
        if residue in outputs:
            return {'kind': 'duplicate-subset', 'masks': [outputs[residue], mask],
                    'residue': residue}
        outputs[residue] = mask
    for a, left in enumerate(residues):
        for b, right in enumerate(residues):
            residue = (left + right) % modulus
            expected = None if a & b else a | b
            if outputs.get(residue) != expected:
                return {'kind': 'basis-pair', 'a': a, 'b': b, 'target': outputs.get(residue),
                        'expected': expected, 'residue': residue}
    return None


def rotate(bits, shift, modulus, mask):
    shift %= modulus
    return ((bits << shift) | (bits >> (modulus - shift))) & mask


def extends(differences, w, modulus):
    return not any((differences >> x) & 1 for x in (w, -w % modulus, -2*w % modulus))


def difference_set(weights, modulus):
    bits, mask = 1, (1 << modulus) - 1
    for w in weights:
        w %= modulus
        if not extends(bits, w, modulus):
            return None
        bits |= (rotate(bits, -w, modulus, mask) | rotate(bits, w, modulus, mask)
                 | rotate(bits, 2*w, modulus, mask))
    return bits


def search(n, modulus, family):
    # Normalize the coefficient of the powers of two to -1. Unit rescalings add no solutions.
    offsets = range(modulus) if family == 'all-offsets' else (1 << (n - 1),)
    checked = viable = tested = accepted = 0
    for k in offsets:
        prefix = [(k - (1 << i)) % modulus for i in range(n - 1)]
        checked += 1
        bits = difference_set(prefix, modulus)
        if bits is None:
            continue
        viable += 1
        # +x and -x both forbidden. The third check rejects 2x in the opposite direction.
        for x in range(1, modulus):
            tested += 1
            if not extends(bits, x, modulus):
                continue
            weights = prefix + [x]
            if basis_oracle(weights, modulus) is not None:
                raise RuntimeError('Difference set disagrees with basis oracle')
            accepted += 1
            winner = {'modulus': modulus, 'offset': k, 'weights': weights}
            return winner, [checked, viable, tested, accepted]
    return None, [checked, viable, tested, accepted]


def two_extensions(n, lower, upper):
    """Keep a full binary projection for n-2 positions; solve for two shifts."""
    prefix, _ = original(n - 2)
    checked = prefixes = pairs = 0
    for m in range(lower, upper + 1):
        checked += 1
        bits = difference_set(prefix, m)
        if bits is None:
            continue
        mask = (1 << m) - 1
        available = [x for x in range(1, m) if extends(bits, x, m)]
        for i, x in enumerate(available):
            prefixes += 1
            shifted = bits | rotate(bits, -x, m, mask) | rotate(bits, x, m, mask) | rotate(bits, 2*x, m, mask)
            for y in available[i+1:]:
                pairs += 1
                if extends(shifted, y, m):
                    weights = prefix + [x, y]
                    if basis_oracle(weights, m) is not None:
                        raise RuntimeError('Two-shift search disagrees with basis oracle')
                    return {'range': [lower, m], 'moduli': checked, 'first_shifts': prefixes,
                            'second_shift_checks': pairs, 'first': {'weights': weights, 'modulus': m}}
    return {'range': [lower, upper], 'moduli': checked, 'first_shifts': prefixes,
            'second_shift_checks': pairs, 'first': None}


def experiment():
    checks = []
    for n in range(1, 9):
        factories = [('original', original), ('kernel', improved), ('shifted-original', shifted_original),
                     ('short-extension', short_extension)]
        if n >= 2:
            factories.append(('even-extension', even_extension))
        instances = [(name, *factory(n)) for name, factory in factories]
        instances.extend((f'two-blocks-{k}', *two_blocks(n, k)) for k in range(n+1))
        for name, weights, modulus in instances:
            witness = basis_oracle(weights, modulus)
            if witness is not None or difference_set(weights, modulus) is None:
                raise RuntimeError(f'Construction failed: {name}, {n}, {witness}')
            checks.append({'family': name, 'n': n, 'modulus': modulus, 'weights': weights,
                           'basis_pairs': 4**n})
    previous = [original(7)[0], improved(7)[0], [4, 6, 7, 49, 90, 172, 336],
                [8, 12, 14, 15, 97, 178, 340]]
    fixed = []
    for weights in previous:
        valid = [m for m in range(576, 1025) if difference_set(weights, m) is not None]
        if valid and basis_oracle(weights, valid[0]) is not None:
            raise RuntimeError('Fixed-vector search disagrees with basis oracle')
        fixed.append({'weights': weights, 'range': [576, 1024], 'valid_moduli': valid})
    structure = []
    for name in ['fixed-offset', 'all-offsets']:
        totals = [0] * 4
        first = None
        for modulus in range(576, 961):
            first, counts = search(7, modulus, name)
            totals = [a + b for a, b in zip(totals, counts)]
            if first:
                break
        structure.append({'family': name, 'from': 576, 'examined_until': modulus,
                          'first': first, 'counts': totals})
    field = []
    for m in [896, 952]:
        winner, counts = search(7, m, 'all-offsets')
        field.append({'modulus': m, 'first': winner, 'counts': counts})
    balanced = two_blocks(7)
    failing_step = ((7-2) * (1 << 3) + 1)
    too_short = ([7, 6, 4] + [8 + failing_step * (1 << j) for j in range(4)],
                 8 + failing_step * (1 << 4))
    return {'checks': checks, 'fixed_vectors': fixed, 'structural_search': structure,
            'field_moduli': field, 'two_extensions': two_extensions(7, 576, 833),
            'balanced': {'weights': balanced[0], 'modulus': balanced[1]},
            'smaller_step_counterexample': {'weights': too_short[0], 'modulus': too_short[1],
                                            'witness': basis_oracle(*too_short)},
            'counterexamples': [
                {'weights': original(7)[0], 'modulus': m,
                 'witness': basis_oracle(original(7)[0], m)}
                for m in [896, 960]
            ]}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    result = experiment()
    with args.output.open('x', encoding='utf-8') as output:
        json.dump(result, output, indent=2)
        output.write('\n')
    print(json.dumps({k: result[k] for k in ('structural_search', 'field_moduli', 'two_extensions')}))
