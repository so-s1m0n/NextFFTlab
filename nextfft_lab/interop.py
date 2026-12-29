"""Portable exact vectors for independent implementations (not timing claims)."""
import argparse
import json
from pathlib import Path

FIELDS = {
    "p998244353": (998244353, 3, (1, 4, 7, 16)),
    "goldilocks": (2**64 - 2**32 + 1, 7, (1, 4, 15, 16)),
}
SOURCE = "https://github.com/openai/math/blob/3344da59991ed94f9ba711217b29c1d760badfa6/preprints/The-logarithmic-exponent-of-finite-Fourier-transforms-November-24-2026/paper.pdf"


def _dense_dft(a, w, p, inverse=False):
    n = len(a)
    w = pow(w, -1, p) if inverse else w
    scale = pow(n, -1, p) if inverse else 1
    return [sum(x * pow(w, i*j, p) for j, x in enumerate(a))*scale % p
            for i in range(n)]


def _walsh(a, p, inverse=False):
    scale = pow(len(a), -1, p) if inverse else 1
    return [scale * sum((-1 if (i & j).bit_count() % 2 else 1) * x
                        for j, x in enumerate(a)) % p for i in range(len(a))]


def _superset(a, p, inverse=False):
    return [sum((-1 if inverse and (j ^ i).bit_count() % 2 else 1) * x
                for j, x in enumerate(a) if j & i == i) % p
            for i in range(len(a))]


def _row(n, p):
    return [(p-1 if i % 4 == 0 else p-2 if i % 4 == 1
             else i*i+3*i+1) % p for i in range(n)]


def generate():
    """Create canonical known answers using direct definitions, not candidate code."""
    document = {"schema": "nextfftlab.exact-vectors.v1", "source": SOURCE,
                "encoding": "canonical unsigned decimal strings", "fields": []}
    for name, (p, g, lengths) in FIELDS.items():
        cases = []

        def add(label, operation, a, expected, **extra):
            cases.append({"id": f"{name}-{label}", "operation": operation,
                          "input": [str(v) for v in a],
                          "expected": [str(v) for v in expected], **extra})

        for n in lengths:
            a = _row(n, p)
            w = pow(g, (p-1)//n, p)
            if len({pow(w, i, p) for i in range(n)}) != n or pow(w,n,p) != 1:
                raise ValueError("nonprimitive root")
            y = _dense_dft(a, w, p)
            add(f"dft-{n}", "cyclic_dft", a, y, root=str(w), inverse=False)
            add(f"idft-{n}", "cyclic_dft", y, _dense_dft(y,w,p,True),
                root=str(w), inverse=True)
        for n in (1, 4, 16):
            a = _row(n, p)
            for op, fn in (("walsh", _walsh), ("superset", _superset)):
                y = fn(a,p)
                add(f"{op}-{n}", op, a, y, inverse=False)
                add(f"i{op}-{n}", op, y, fn(y,p,True), inverse=True)
        a,b = _row(5,p),[0,2,p-1]
        product = [0]*(len(a)+len(b)-1)
        for i,x in enumerate(a):
            for j,y in enumerate(b):
                product[i+j] = (product[i+j]+x*y)%p
        add("convolution", "polynomial_product", a, product,
            rhs=[str(v) for v in b])
        a = _row(5,p)
        q = 3 if name == "p998244353" else 7
        if len({pow(q,i,p) for i in range(len(a))}) != len(a):
            raise ValueError("duplicate interpolation node")
        y = [sum(x*pow(q,i*j,p) for j,x in enumerate(a))%p for i in range(len(a))]
        add("geometric-5", "geometric", a, y, ratio=str(q), inverse=False)
        # Exact inverse known from the independently evaluated input polynomial.
        add("igeometric-5", "geometric", y, a, ratio=str(q), inverse=True)
        document["fields"].append({"id": name, "modulus": str(p),
                                   "generator": str(g), "cases": cases})
    return document


def _unique_pairs(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"duplicate JSON key: {key}")
        result[key] = value
    return result


def check(path):
    """Detect any fixture drift, then exercise the local implementation separately."""
    from .exact import P, root, radix2, bluestein, convolution
    from .geometric import NewtonPlan
    from .shear_word import tensor_shear_word
    from .walsh import walsh

    document = json.loads(Path(path).read_text(encoding="utf-8"),
                          object_pairs_hook=_unique_pairs)
    if json.dumps(document, sort_keys=True) != json.dumps(generate(), sort_keys=True):
        raise ValueError("fixture differs from the canonical direct oracle")
    local = reference_only = 0
    for field in document["fields"]:
        if int(field["modulus"]) != P:
            reference_only += len(field["cases"])
            continue  # No Goldilocks implementation is claimed by NextFFTlab.
        for c in field["cases"]:
            a = list(map(int,c["input"]))
            op = c["operation"]
            inv = c.get("inverse",False)
            if op == "cyclic_dft":
                if root(len(a)) != int(c["root"]):
                    raise AssertionError("field/root convention mismatch")
                observed = (radix2 if len(a)&(len(a)-1)==0 else bluestein)(a,inv)
            elif op == "walsh":
                observed = walsh(a,inv)
            elif op == "superset":
                observed = tensor_shear_word(a,inverse=inv)
            elif op == "polynomial_product":
                observed = convolution(a,list(map(int,c["rhs"])))
            elif op == "geometric":
                observed = NewtonPlan.build(len(a),int(c["ratio"])).apply(a,inv)
            else:
                raise ValueError("unknown operation")
            if observed != list(map(int,c["expected"])):
                raise AssertionError(f"candidate mismatch: {c['id']}")
            local += 1
    return {"schema": document["schema"], "nextfft_verified":local,
            "goldilocks_reference_only":reference_only}


def rust_example():
    """Emit a small adapter for log-fft 0.1.3; no Rust dependency at generation."""
    lines = ["use log_fft::{Dft, Fp, ChirpZ, InverseChirpZ, convolve};",
             "fn main() {", "let mut checked = 0;"]

    def vector(values):
        return "vec![" + ",".join(f"Fp::new({v}u64)" for v in values) + "]"

    for c in generate()["fields"][1]["cases"]:
        op, n = c["operation"], len(c["input"])
        if op == "cyclic_dft":
            direction = "inverse" if c["inverse"] else "forward"
            call = f"Dft::new({n}).{direction}(&a)"
        elif op == "polynomial_product":
            call = f"convolve(&a, &{vector(c['rhs'])})"
        elif op == "geometric":
            q = f"Fp::new({c['ratio']}u64)"
            if c["inverse"]:
                call = f"InverseChirpZ::new({n}, {q}).apply(&a)"
            else:
                call = f"ChirpZ::new({n}, {len(c['expected'])}, {q}).apply(&a)"
        else:
            continue  # No WHT or subset-shear compatibility claim.
        lines.extend(["{let a=" + vector(c["input"]) + ";",
                      f'assert_eq!({call}, {vector(c["expected"])}, "{c["id"]}");',
                      "checked+=1;}"])
    lines.extend(['println!("Goldilocks cross-library vectors matched: {}",checked);',
                  "}"])
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--write",type=Path,metavar="PATH")
    group.add_argument("--check",type=Path,metavar="PATH")
    group.add_argument("--emit-log-fft",type=Path,metavar="RUST_PATH")
    args = parser.parse_args()
    if args.write:
        if args.write.exists():
            raise FileExistsError(args.write)
        args.write.parent.mkdir(parents=True,exist_ok=True)
        with args.write.open("x",encoding="utf-8",newline="\n") as f:
            f.write(json.dumps(generate(),indent=2)+"\n")
    elif args.emit_log_fft:
        with args.emit_log_fft.open("x",encoding="utf-8",newline="\n") as f:
            f.write(rust_example())
    else:
        print(json.dumps(check(args.check),indent=2))


if __name__ == "__main__":
    main()
