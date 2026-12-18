"""Independent check of the campaign CSVs (does not use the MATLAB analysis) and
bootstrap intervals of the 10% BLER crossings. Configuration is read from the
records (G and TBS), not from the scenario names the MATLAB analysis uses."""
import csv, glob, math, os, sys
import numpy as np
from collections import defaultdict, OrderedDict
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','results','lenovo')
SHA='48b5440e07fdedeee3811698e583b223fca86d544a39e590b5b1b79719dddb8e'            # v2, scenarios 1 to 22
if sys.argv[1:]==['drift']: root=os.path.join(root,'drift'); SHA='6c721b198a61697acb53e1df833bcd936bca372d290b81bdc9b6d121e2a6f742'   # v4, scenarios 23 to 30
if sys.argv[1:]==['i2a_original']: root=os.path.join(root,'I2a_original'); SHA='06e05061be39471f88541d35eeb9ba2324a3bb844b931d505a6e29a82386a429'   # v3, I2a as pre-registered
c=os.path.join(root,'campaign')
grid={q['scenario']:[float(v) for v in q['snrs'].split()] for q in csv.DictReader(open(os.path.join(root,'campaign_grid.csv')))}
added=os.path.join(root,'campaign_grid_added.csv')
for q in (csv.DictReader(open(added)) if os.path.exists(added) else []): grid[q['scenario']]=sorted(set(grid[q['scenario']])|{float(v) for v in q['snrs'].split()})
OLD=['R0','R1LS','R1LMMSE','R3','R5_LS','R5c_LS','CRC_LS','R5_LMMSE','R5c_LMMSE','CRC_LMMSE']
NEW=[g+'_'+v for v in('LS','LMMSE') for g in('G1','G1q','G2','H5','H5c')]; R=OLD+NEW; RULES=R[4:]
CFG={16224:(0,0),14976:(1,0),13728:(2,0),8112:(0,1),7488:(1,1),6864:(2,1)}      # G -> AddPos, QPSK
files=glob.glob(os.path.join(c,'campaign_*_snr*.csv')); seeds=set(); n=0; bad=0
H=defaultdict(lambda: defaultdict(int)); RB=defaultdict(lambda: np.zeros(len(RULES))); T=defaultdict(lambda: np.zeros(3)); HF=defaultdict(lambda: np.zeros((len(RULES),2)))
for f in files:
    k=0
    for q in csv.DictReader(open(f)):
        k+=1; n+=1; s=int(float(q['slotSeed'])); seeds.add(s)
        want=10**8*int(q['scenarioIdx'])+10**6*int(q['snrIdx'])+1000*int(q['seedIdx'])+int(q['slotIdx'])
        if s!=want or q['scriptSHA']!=SHA or float(q['snr_dB']) not in grid[q['scenario']] or q['gpu']!='1': bad+=1
        e0,e1a,e1b,e3=(int(q['crcErr_'+r]) for r in OLD[:4]); ap,qp=CFG[int(q['G'])]
        fd=float(q['doppler_est']); tf=(not math.isnan(fd)) and round(fd,6)>500; td=round(float(q['delay_est_ns']),6)>300
        use={}; own={}
        for v,e1 in(('LS',e1a),('LMMSE',e1b)):
            a=float(q['d_'+v])>.05; b=int(q['nS_'+v])>0 and not float(q['vote_'+v])>.5; g=ap not in(0,1)
            use.update({'R5_'+v:a,'R5c_'+v:b,'CRC_'+v:bool(e3),'G1_'+v:g,'G1q_'+v:g or bool(qp),'G2_'+v:g or tf or td,'H5_'+v:g or a,'H5c_'+v:g or b})
            for r in RULES:
                if r.endswith('_'+v): own[r]=e1
        err=[(own[r]&e3 if r.startswith('CRC') else own[r] if use[r] else e3) for r in RULES]
        key=(q['scenario'],float(q['snr_dB'])); H[key][tuple([e0,e1a,e1b,e3]+err)]+=1
        RB[key]+=[use[r] for r in RULES]; T[key]+=[tf,td,tf or td]
        HF[key]+=[(use[r] and own[r] and not e3, (not use[r]) and e3 and not own[r]) for r in RULES]
    if k!=200: bad+=1; print('rows',k,f)
exp=sum(map(len,grid.values())); print('files %d (expected %d), rows %d (expected %d), distinct seeds %d, bad %d'%(len(files),exp*10,n,exp*2000,len(seeds),bad))
assert len(files)==exp*10 and n==exp*2000 and len(seeds)==n and bad==0
P={(q['scenario'],float(q['snr_dB']),q['rule']):q for q in csv.DictReader(open(os.path.join(c,'summary_points.csv')))}
assert len(P)==exp*len(R); m=[0,0,0,0,0]
for key,h in H.items():
    for i,r in enumerate(R):
        p=P[key+(r,)]; m[0]=max(m[0],abs(sum(w*o[i] for o,w in h.items())/2000-float(p['BLER'])))
        if i>3:
            m[1]=max(m[1],abs(RB[key][i-4]/2000-float(p['rollback'])))
            if not r.startswith('CRC'): m[2]=max(m[2],abs(HF[key][i-4][0]/2000-float(p['harmfulRollback']))); m[3]=max(m[3],abs(HF[key][i-4][1]/2000-float(p['falseTrust'])))
for q in csv.DictReader(open(os.path.join(c,'summary_g2_tests.csv'))): m[4]=max(m[4],*abs(T[q['scenario'],float(q['snr_dB'])]/2000-[float(q[k]) for k in('dopplerTest','delayTest','either')]))
print('largest difference to the MATLAB summary: BLER %g, rollback %g, harmful %g, false trust %g, G2 tests %g'%tuple(m)); assert max(m)<1e-12
def cross(s,b):
    for i in range(len(s)-1):
        if b[i]>.1>=b[i+1]:
            g=math.log10 if b[i+1]>0 else (lambda x:x)
            return s[i]+(g(.1)-g(b[i]))/(g(b[i+1])-g(b[i]))*(s[i+1]-s[i])
    return None
# Slots are independent, so joint outcomes are resampled at each SNR (pairing kept). The ten original
# streams are drawn first with the original seed; the new rules split those draws with a second seed,
# so intervals published before the gates were added stay exactly the same.
rng=np.random.default_rng(20261218); rng2=np.random.default_rng(20261219); out=[]; B=1000
order=defaultdict(list)                       # first-seen order of the original outcomes, as in the earlier version
for key,h in H.items():
    for o in h:
        if o[:10] not in order[key]: order[key].append(o[:10])
for sc,g in grid.items():
    M=[]
    for s in g:
        h=H[sc,s]; ks=order[sc,s]; w=[sum(x for o,x in h.items() if o[:10]==k) for k in ks]
        D=rng.multinomial(2000,np.array(w)/2000,size=B); mt=D@np.array(ks)/2000; ex=np.zeros((B,len(NEW)))
        for j,k in enumerate(ks):
            sub=[(o[10:],x) for o,x in h.items() if o[:10]==k]; pr=np.array([x for _,x in sub])/w[j]
            ex+=rng2.multinomial(D[:,j],pr)@np.array([o for o,_ in sub])/2000
        M.append(np.hstack([mt,ex]))
    est=[cross(g,[sum(x*o[i] for o,x in H[sc,s].items())/2000 for s in g]) for i in range(len(R))]
    bs=[[cross(g,[float(a[t,i]) for a in M]) for i in range(len(R))] for t in range(B)]
    def ci(x):
        y=sorted(v for v in x if v is not None); return (y[int(.025*len(y))],y[int(.975*len(y))-1]) if len(y)>=.95*B else (None,None)
    row=OrderedDict(scenario=sc)
    def put(i): row[R[i]]=est[i]; row[R[i]+'_lo'],row[R[i]+'_hi']=ci([b[i] for b in bs]) if est[i] is not None else (None,None)
    def diff(nme,i,j):
        ok=est[i] is not None and est[j] is not None; row[nme]=est[i]-est[j] if ok else None
        row[nme+'_lo'],row[nme+'_hi']=ci([b[i]-b[j] if None not in(b[i],b[j]) else None for b in bs]) if ok else (None,None)
    for i in range(10): put(i)
    for nme,i,j in(('R1LS-R3',1,3),('R1LMMSE-R3',2,3),('R3-R5_LS',3,4),('R3-R5c_LS',3,5),('R3-R5_LMMSE',3,7),('R3-R5c_LMMSE',3,8)): diff(nme,i,j)
    for i in range(10,len(R)): put(i)
    for i in range(4,len(R)):
        if 'R3-'+R[i] not in row: diff('R3-'+R[i],3,i)
        o=1 if R[i].endswith('_LS') else 2; diff(R[o]+'-'+R[i],o,i)
    out.append(row)
with open(os.path.join(c,'crossings_bootstrap.csv'),'w',newline='') as f:
    w=csv.DictWriter(f,out[0].keys()); w.writeheader(); w.writerows(out)
print('crossings written: %d scenarios, %d rules'%(len(out),len(R)))
