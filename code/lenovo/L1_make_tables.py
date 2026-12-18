"""Build the latency tables from the raw per-repetition CSVs (ms)."""
import csv, statistics as st, math, os
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','results','lenovo','L1_latency')
def load(tag):
    with open(os.path.join(D,f'raw_ms_{tag}.csv')) as f: rows=list(csv.DictReader(f))
    return {k:[float(r[k]) for r in rows] for k in rows[0] if rows[0][k] not in('','NaN')}
def pct(v,p):  # same rule as MATLAB prctile
    v=sorted(v); n=len(v); x=p/100*n+.5; i=min(max(int(math.floor(x)),1),n); j=min(i+1,n)
    return v[i-1]+(x-i)*(v[j-1]-v[i-1]) if 1<=x<=n else v[0 if x<1 else -1]
def table(tag,base='R3only'):
    d=load(tag); n=len(next(iter(d.values()))); b=d[base]
    L=[f'`raw_ms_{tag}.csv`, {n} timed repetitions','','| Item | mean | median | std | p95 | min | max | vs R3-only (mean) | vs R3-only (median) |','|---|---|---|---|---|---|---|---|---|']
    for k,v in d.items():
        pipe=k.startswith(('R3only','R5_','R5c_','CRC_'))
        o=[f'{100*(f(v)/f(b)-1):+.1f}%' if pipe and k!=base else '' for f in(st.mean,st.median)]
        L.append(f'| {k} | '+' | '.join(f'{x:.2f}' for x in(st.mean(v),st.median(v),st.stdev(v),pct(v,95),min(v),max(v)))+f' | {o[0]} | {o[1]} |')
    return '\n'.join(L)
if __name__=='__main__':
    for t in('single_blocked_n100','pools_blocked_n100','single_mixed_subset_n30','single_mixed_n100','single_mixed_n30'): print(table(t)+'\n')
