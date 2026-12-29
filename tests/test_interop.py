import json
import pytest
from pathlib import Path
from nextfft_lab.interop import check, generate, rust_example, FIELDS


def test_checked_in_vectors():
    actual = check(Path(__file__).parents[1] / "fixtures/exact-vectors-v1.json")
    assert actual["nextfft_verified"] == 23
    assert actual["goldilocks_reference_only"] == 23


def test_portable_encodings():
    data = generate()
    assert len({c["id"] for f in data["fields"] for c in f["cases"]}) == 46
    for f in data["fields"]:
        p = FIELDS[f["id"]][0]
        for c in f["cases"]:
            for v in c["input"] + c["expected"] + c.get("rhs", []):
                assert type(v) is str and str(int(v)) == v and 0 <= int(v) < p
    assert int(data["fields"][1]["cases"][0]["input"][0]) > 2**53


@pytest.mark.parametrize("mutation", ["value","number","root","omit","duplicate","modulus"])
def test_fixture_rejects_mutations(tmp_path, mutation):
    payload = generate()
    f = payload["fields"][0]
    c = f["cases"][0]
    if mutation == "value":
        c["expected"][0] = "0"
    elif mutation == "number":
        c["input"][0] = int(c["input"][0])
    elif mutation == "root":
        c["root"] = "0"
    elif mutation == "omit":
        f["cases"].pop()
    elif mutation == "duplicate":
        f["cases"].append(c)
    elif mutation == "modulus":
        f["modulus"] = "3"
    path = tmp_path / "bad.json"
    path.write_text(json.dumps(payload), encoding="utf-8")
    with pytest.raises(ValueError, match="canonical direct oracle"):
        check(path)


def test_rejects_duplicate_json_keys(tmp_path):
    path = tmp_path / "bad.json"
    path.write_text('{"schema":"x","schema":"y"}', encoding="utf-8")
    with pytest.raises(ValueError, match="duplicate JSON key"):
        check(path)



def test_rust_adapter_uses_only_supported_operations():
    generated = rust_example()
    assert generated.count("assert_eq!") == 11
    assert "goldilocks-idft-15" in generated
    assert "goldilocks-igeometric-5" in generated
    assert "goldilocks-walsh" not in generated
    assert "goldilocks-superset" not in generated
    assert "18446744069414584320u64" in generated
