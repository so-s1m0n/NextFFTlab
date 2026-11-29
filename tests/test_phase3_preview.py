"""Offline release checks for Phase 3 research artifacts."""

import json
import random
from pathlib import Path

import pytest


PHASE3 = Path(__file__).resolve().parents[1] / "research" / "phase3"


@pytest.fixture(autouse=True)
def phase3_imports(monkeypatch):
    monkeypatch.syspath_prepend(str(PHASE3 / "experiments"))


def test_linear_extrema_and_counterexample():
    from phase3_support import bitset_check, independent_check

    for weights in ([4, 6, 7, 49, 90, 172, 336], [8, 12, 14, 15, 97, 178, 340]):
        assert sum(weights) == 664
        assert bitset_check(weights)
        assert independent_check(weights)
    invalid = [4, 10, 12, 15, 81, 142, 265]
    assert not bitset_check(invalid)
    assert not independent_check(invalid)


def test_cyclic_constructions_and_smaller_step_failure():
    from phase3_cyclic import basis_oracle, difference_set, even_extension, original, two_blocks

    for n in range(2, 8):
        constructions = [original(n), even_extension(n)]
        constructions.extend(two_blocks(n, k) for k in range(n + 1))
        for weights, modulus in constructions:
            assert basis_oracle(weights, modulus) is None
            assert difference_set(weights, modulus) is not None
    data = json.loads((PHASE3 / "data" / "phase3-cyclic-two-blocks-search.json").read_text())
    case = data["smaller_step_counterexample"]
    assert basis_oracle(case["weights"], case["modulus"]) == case["witness"]


def test_abelian_coefficients_and_basis():
    from phase3_abelian import verify_all

    cases = verify_all()
    assert sum(c["coefficients"] for c in cases) == 1_398_096
    assert sum(c["basis_pairs"] for c in cases) == 1_398_096
    assert all(c["order"] == (c["n"] + 2) * 2 ** (c["n"] - 1) for c in cases)


def test_product_group_transform_against_independent_oracles():
    from phase3_abelian import PRIME, check_dense_group_product, direct, group_convolve, ranked

    assert len(check_dense_group_product()) == 4
    n = 7
    rng = random.Random(827)
    f, g = ([rng.randrange(-PRIME, PRIME) for _ in range(1 << n)] for _ in range(2))
    expected = direct(f, g, PRIME)
    assert group_convolve(f, g, n) == expected
    assert ranked(f, g, n, PRIME) == expected
    with pytest.raises(ValueError):
        group_convolve(f[:-1], g, n)


def test_classification_at_equality_and_polynomial_folding():
    from phase3_classify import relation_examples, scan, specialize

    recorded = json.loads((PHASE3 / "data" / "phase3-classification-final.json").read_text())
    # JSON normalization converts tuples from the generator to archived lists.
    reproduced = json.loads(json.dumps([row for n in (2, 3, 4) for row in scan(n)]))
    assert reproduced == recorded["exhaustive"]
    assert specialize() == recorded["polynomial_fold"]
    assert sum(row["cases"] for row in recorded["polynomial_fold"]) == 48
    assert json.loads(json.dumps(relation_examples())) == recorded["strict_separation"]


def test_modular_encodings_with_z3():
    pytest.importorskip("z3")
    from phase3_cyclic import even_extension, original, two_blocks
    from phase3_verify import z3_collision

    for factory in (original, even_extension, two_blocks):
        weights, modulus = factory(7)
        assert z3_collision(weights, modulus)["status"] == "unsat"
    assert z3_collision([8, 12, 14, 15, 97, 178, 340], 1024)["status"] == "sat"
