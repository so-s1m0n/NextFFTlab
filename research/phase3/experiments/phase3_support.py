"""Offline helpers for the archived linear-research experiments."""

from verifier import counterexample


def valid_shape(weights, n):
    return (
        isinstance(weights, list)
        and len(weights) == n
        and all(type(w) is int and 0 < w <= 100_000 for w in weights)
        and len(set(weights)) == n
        and sum(weights) <= 200_000
    )


def bitset_check(weights):
    binary, overlap = 1, 0
    for w in weights:
        shifted = binary << w
        if binary & shifted:
            return False
        overlap |= (overlap << w) | (overlap << (2*w)) | (binary << (2*w))
        binary |= shifted
        if binary & overlap:
            return False
    return True


def independent_check(weights):
    return counterexample(weights) is None


def baseline(n):
    choices = [[3**i for i in range(n)], [2*(1 << n)+(1 << i) for i in range(n)]]
    return min(choices, key=sum)
