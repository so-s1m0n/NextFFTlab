"""Exact independent four-point matrix checks for the modular halving kernel."""
from random import Random

from nextfft_lab.binary_kernel import _pair_query
from nextfft_lab.exact import P


def _dense(block):
    # Coefficient -1/2 precisely when both binary coordinates differ.
    return [
        sum((-1 if (x ^ output) == 3 else 1) * block[x]
            for x in range(4)) * pow(2, -1, P) % P
        for output in range(4)
    ]


def test_pair_kernel_direct_matrix_and_involution():
    rng = Random(20261223)
    cases = [[int(i == j) for j in range(4)] for i in range(4)]
    cases += [[0, P - 1, -P, 2 * P], [-1, -2, -3, -4]]
    cases += [[rng.randrange(-2 * P, 2 * P) for _ in range(4)]
              for _ in range(4096)]
    for block in cases:
        result = _pair_query(block, 0, 1)
        assert result == _dense(block)
        assert _pair_query(result, 0, 1) == [x % P for x in block]
