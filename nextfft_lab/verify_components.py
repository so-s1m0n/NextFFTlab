"""Dependency-free, bounded first-run checks for the public research components."""
import json

from .exact import P, direct, radix2, convolution
from .geometric import NewtonPlan
from .shear_word import tensor_shear_word
from .walsh import walsh


def verify():
    """Return named exact comparisons; raise even when Python runs with -O."""
    rows = []

    def check(name, observed, expected):
        if observed != expected:
            raise AssertionError(f"{name}: {observed!r} != {expected!r}")
        rows.append({"check": name, "passed": True})

    x = [2, 3, 5, 7]
    check("cyclic NTT vs dense oracle", radix2(x), direct(x))
    check("cyclic NTT inverse", radix2(radix2(x), inverse=True), x)
    expected = [
        sum((-1 if (i & j).bit_count() % 2 else 1) * v
            for j, v in enumerate(x)) % P
        for i in range(len(x))
    ]
    check("Walsh vs character matrix", walsh(x), expected)
    check("Walsh inverse", walsh(expected, inverse=True), x)
    check("polynomial convolution vs hand calculation",
          convolution([2, 3], [5, 7]), [10, 29, 21])
    coeffs = [2, 5, 7]
    plan = NewtonPlan.build(3, 3)
    expected = [
        sum(c * pow(3, i * j, P) for j, c in enumerate(coeffs)) % P
        for i in range(len(coeffs))
    ]
    check("geometric evaluation vs dense polynomial", plan.apply(coeffs), expected)
    check("geometric interpolation", plan.apply(expected, inverse=True), coeffs)
    check("superset zeta vs explicit sums", tensor_shear_word(x), [17, 10, 12, 7])
    check("superset Mobius inverse", tensor_shear_word([17, 10, 12, 7], inverse=True), x)
    try:
        walsh([1, 2, 3])
    except ValueError:
        rows.append({"check": "unsupported Walsh length rejected", "passed": True})
    else:
        raise AssertionError("unsupported Walsh length accepted")
    return {
        "scope": "bounded exact component checks; not a speed or full-theorem claim",
        "modulus": P,
        "checks": rows,
    }


def main():
    print(json.dumps(verify(), indent=2))


if __name__ == "__main__":
    main()
