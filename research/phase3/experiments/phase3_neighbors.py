"""Search the Phase 3 budget subject to retaining a subset of the six seed weights."""
import argparse
import json
import time
from itertools import combinations
from pathlib import Path

from phase3 import SEED, difference_bits, forbidden
from phase3_support import bitset_check, independent_check


def search(bound, retain):
    groups = []
    winner = None
    added_count = 7-retain
    for anchors in combinations(SEED, retain):
        checked, viable = [0] * added_count, [0] * added_count
        subtotal = sum(anchors)
        group_best = None

        def extend(prefix, bits, total, previous):
            nonlocal group_best
            depth = len(prefix)
            left = added_count-depth
            maximum = (bound-total-left*(left-1)//2)//left
            for w in range(previous+1, maximum+1):
                checked[depth] += 1
                if forbidden(bits, total, w):
                    continue
                viable[depth] += 1
                if left > 1:
                    extend((*prefix, w), bits | bits << w | bits << (2*w) | bits << (3*w),
                           total+w, w)
                else:
                    weights = tuple(sorted((*anchors, *prefix, w)))
                    if not bitset_check(weights) or not independent_check(weights):
                        raise RuntimeError('Verifier disagreement')
                    candidate = (total+w, weights)
                    if group_best is None or candidate < group_best:
                        group_best = candidate

        extend((), difference_bits(anchors), subtotal, 0)
        groups.append({'anchors': anchors, 'checked': checked, 'viable': viable, 'best': group_best})
        if group_best is not None and (winner is None or group_best < winner):
            winner = group_best
    return {'seed': SEED, 'bound': bound, 'retain': retain, 'groups': groups, 'best': winner}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bound', type=int, default=689)
    parser.add_argument('--retain', type=int, choices=(3, 4, 5), default=4)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    if not 1 <= args.bound <= 1093:
        parser.error('bound must be between 1 and 1093')
    start = time.monotonic()
    report = search(args.bound, args.retain)
    report['seconds'] = time.monotonic() - start
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open('x', encoding='utf-8') as output:
        json.dump(report, output, indent=2)
        output.write('\n')
    print(json.dumps({'best': report['best'], 'seconds': report['seconds'],
                      'checked': [sum(g['checked'][i] for g in report['groups'])
                                  for i in range(7-args.retain)]}))
