"""Exhaustively test extensions retaining at least five weights of the Phase 3 seed."""
import argparse
import hashlib
import json
from itertools import combinations
from pathlib import Path

from phase3_support import baseline, bitset_check, independent_check
from verifier import counterexample

SEED = (4, 10, 12, 15, 81, 142)


def difference_bits(weights):
    # Normalize coefficient range [-1,2] to [0,3] by adding sum(weights).
    bits = 1
    for w in weights:
        bits = bits | bits << w | bits << (2 * w) | bits << (3 * w)
    return bits


def forbidden(bits, offset, x):
    return any(i >= 0 and (bits >> i) & 1 for i in (offset + x, offset - x, offset - 2*x))


def search(bound):
    if not independent_check(SEED):
        raise RuntimeError('Invalid seed')
    winner = None
    groups = []
    for prefix in combinations(SEED, 5):
        subtotal = sum(prefix)
        offset = difference_bits(prefix)
        group = {'prefix': prefix, 'pairs': 0, 'pruned_first_weight': 0, 'valid': 0, 'best': None}
        budget = bound - subtotal
        for x in range(1, (budget - 1)//2 + 1):
            group['pairs'] += budget - 2*x
            if forbidden(offset, subtotal, x):
                group['pruned_first_weight'] += budget - 2*x
                continue
            bits = offset | offset << x | offset << (2*x) | offset << (3*x)
            for y in range(x+1, budget-x+1):
                if forbidden(bits, subtotal+x, y):
                    continue
                weights = tuple(sorted((*prefix, x, y)))
                group['valid'] += 1
                if not bitset_check(weights) or not independent_check(weights):
                    raise RuntimeError('Verifier disagreement')
                candidate = (sum(weights), weights)
                if group['best'] is None or candidate < group['best']:
                    group['best'] = candidate
                if winner is None or candidate < winner:
                    winner = candidate
        groups.append(group)
    # A five-weight group can double-count a seven-weight set containing all six seed weights.
    return {'seed': SEED, 'bound': bound, 'groups': groups, 'best': winner,
            'baseline': baseline(7),
            'counterexample': {'weights': sorted((*SEED, 265)),
                               'witness': counterexample(sorted((*SEED, 265)))},
            'source_sha256': hashlib.sha256(Path(__file__).read_bytes()).hexdigest()}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bound', type=int, default=sum(baseline(7)))
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    if not 1 <= args.bound <= 4096:
        parser.error('bound must be between 1 and 4096')
    report = search(args.bound)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open('x', encoding='utf-8') as output:
        json.dump(report, output, indent=2)
        output.write('\n')
    print(json.dumps(report))
