from nextfft_lab import verify_components


def test_public_first_run():
    report = verify_components.verify()
    assert report["modulus"] == 998244353
    assert len(report["checks"]) == 10
    assert len({case["check"] for case in report["checks"]}) == 10
    assert all(case["passed"] for case in report["checks"])


def test_first_run_does_not_hide_mismatch(monkeypatch):
    import pytest
    monkeypatch.setattr(verify_components, "radix2", lambda x: [0] * len(x))
    with pytest.raises(AssertionError, match="cyclic NTT vs dense oracle"):
        verify_components.verify()


def test_first_run_does_not_accept_invalid_length(monkeypatch):
    import pytest
    real = verify_components.walsh
    monkeypatch.setattr(verify_components, "walsh",
                        lambda x, **kw: [0, 0, 0] if len(x) == 3 else real(x, **kw))
    with pytest.raises(AssertionError, match="unsupported Walsh length accepted"):
        verify_components.verify()
