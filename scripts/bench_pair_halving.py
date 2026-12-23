import sys, json, platform, resource, time, statistics, random
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from nextfft_lab.binary_kernel import _pair_query as new
from nextfft_lab import compact_template as compact
from nextfft_lab.exact import P
from nextfft_lab.spectral_repair import HALF
from nextfft_lab.walsh import walsh
def old(row,position,half_bits):
    first=1<<position
    second=first<<half_bits
    masks=(0,first,second,first|second)
    out=row.copy()
    for base in range(len(row)):
        if base & masks[-1]: continue
        source=[row[base|mask] for mask in masks]
        total=sum(source)
        for k,mask in enumerate(masks):
            opposite = k ^ 3
            out[base | mask] = HALF * (total - 2 * source[opposite]) % P
    return out
rng=random.Random(20261223)
# Independent direct signed kernel for one block.
def dense(a):
    return [sum(((-1 if ((x^s)&1 and ((x^s)>>1)&1) else 1) * a[x]) for x in range(4))*pow(2,-1,P)%P for s in range(4)]
cases=[[int(i==j) for j in range(4)] for i in range(4)] + [[0,P-1,-P,2*P],[-1,-2,-3,-4]]
cases += [[rng.randrange(-2*P,2*P) for _ in range(4)] for _ in range(4096)]
for a in cases:
    assert new(a,0,1)==dense(a)==old(a,0,1)
    assert new(new(a,0,1),0,1)==[x%P for x in a]
print("pair direct oracle cases",len(cases),flush=True)
rng=random.Random(20261126)
batch=[[[rng.randrange(P) for _ in range(256)] for _ in range(128)] for _ in range(4)]
plan=compact.compile_compact_square_template()
def classical():return [[walsh(row) for row in block] for block in batch]
expected=classical()
def run(which):
    if which=="classical":return classical()
    compact._pair_query=old if which=="old" else new
    return plan.apply(batch)
samples={k:[] for k in ("old","new","classical")}
for name in samples:
    assert run(name)==expected
for i in range(7):
    order=list(samples); rng.shuffle(order)
    for name in order:
        t=time.perf_counter_ns()
        result=run(name); elapsed=time.perf_counter_ns()-t
        assert result==expected
        samples[name].append(elapsed)
        del result
    print("round",i+1,{k:round(samples[k][-1]/1e6,3) for k in samples},flush=True)
out={"base_commit":"cf5de0a83461a0df993ef98908bdf969f246dc2f","python":sys.version,"platform":platform.platform(),"cpu":next((l.split(":",1)[1].strip() for l in open("/proc/cpuinfo") if l.startswith("model name")),"unknown"),"seed":20261126,"rows":512,"length":256,"modulus":P,"direct_oracle_cases":len(cases),"exact_agreement":True,"samples_ns":samples,"median_ns":{k:statistics.median(v) for k,v in samples.items()},"peak_process_rss_bytes":resource.getrusage(resource.RUSAGE_SELF).ru_maxrss*1024,"axis_calls":plan.pair_calls_per_stage*plan.stages*2}
print(json.dumps(out,indent=2)); Path(sys.argv[1] if len(sys.argv) > 1 else "pair-halving-local.json").write_text(json.dumps(out,indent=2)+"\n")
