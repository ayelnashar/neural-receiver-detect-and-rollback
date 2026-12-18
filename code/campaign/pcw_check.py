"""Separate check of summary_pcw.csv: every record, the seeds, the overlap with the v2 campaign, means, and the
intervals with different random draws (seed 20261223)."""
import csv,glob,os
import numpy as np
L=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','results','lenovo'); C=os.path.join(L,'pcw','campaign'); SHA='9e3a2f737023673bac6d829be8d1f038524854e7dc9b1d107ae917eec106cbac'
R=['R1LS','R1LMMSE','R3']; D={}; seeds=set(); bad=0; n=0; ov=0; diff=set(); files=glob.glob(os.path.join(C,'campaign_*_snr*.csv')); G={'baseline':14976,'dmrs_2':13728}
for f in files:
    q=list(csv.DictReader(open(f))); g=os.path.join(L,'campaign',os.path.basename(f)); bad+=len(q)!=200
    old=list(csv.DictReader(open(g))) if os.path.exists(g) else None
    for i,r in enumerate(q):
        n+=1; s=int(float(r['slotSeed'])); seeds.add(s); want=10**8*int(r['scenarioIdx'])+10**6*int(r['snrIdx'])+1000*int(r['seedIdx'])+int(r['slotIdx']); p=[float(r['p_cw_'+x]) for x in R]; N=int(r['G'])
        bad+=s!=want or r['scriptSHA']!=SHA or r['gpu']!='1' or N!=G[r['scenario']] or any(not 0<=v<=float(r['bitErr_'+x])/N+1e-12 or abs(v*N-round(v*N))>1e-6 for v,x in zip(p,R))
        D.setdefault((r['scenario'],float(r['snr_dB'])),[]).append([round(v*N)/N for v in p])
        if old: ov+=1; diff|={k for k in old[i] if k not in('scriptSHA','slot_ms') and old[i][k]!=r[k]}
print('files %d (expected 220), rows %d (expected 44000), distinct seeds %d, bad %d'%(len(files),n,len(seeds),bad)); assert len(files)==220 and n==len(seeds)==44000 and bad==0
print('slots also in the v2 campaign: %d, columns that differ: %s'%(ov,diff or 'none')); assert ov and not diff
rng=np.random.default_rng(20261223); W={(q['scenario'],q['snr_dB'],q['receiver']):q for q in csv.DictReader(open(os.path.join(L,'pcw','summary_pcw.csv')))}; assert len(W)==2*12*3; m=0; rel=0
def cmp(sc,lab,mean,bs):
    global m,rel
    bs=np.sort(bs,0)
    for j,x in enumerate(R):
        q=W[sc,lab,x]; m=max(m,abs(float(q['p_cw'])-mean[j])); w=float(q['hi95'])-float(q['lo95'])
        for a,b in((bs[25,j],q['lo95']),(bs[974,j],q['hi95'])): rel=max(rel,abs(a-float(b))/w if w>0 else abs(a-float(b)))
for sc in G:
    P=[];Q=[]
    for s in range(-2,19,2):
        a=np.array(D[sc,float(s)]); assert a.shape==(2000,3); b=np.array([a[rng.integers(0,2000,2000)].mean(0) for _ in range(1000)]); cmp(sc,str(s),a.mean(0),b)
        if s>=12: P.append(a.mean(0)); Q.append(b)
    cmp(sc,'plateau 12-18',np.mean(P,0),np.mean(Q,0))
print('largest difference of a mean: %.2g; largest shift of an interval limit with other draws: %.0f%% of the interval width'%(m,100*rel)); assert m<1e-12
