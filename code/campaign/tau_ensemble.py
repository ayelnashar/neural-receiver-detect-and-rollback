"""Tau sweep of R5 and the OR / AND ensembles, offline from the saved records (specification: reports/prespecification_pcw_tau.md).
Repeats the bootstrap of check_records.py with identical draws and splits them further for the new rules, so every
published interval must come out unchanged (asserted). Writes summary_tau.csv and summary_ensemble.csv."""
import csv,glob,math,os
import numpy as np
from collections import defaultdict
L=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','results','lenovo'); OUT=os.path.join(L,'tau_ensemble'); os.makedirs(OUT,exist_ok=True)
TAUS=[.01,.02,.05,.10,.20,.50]; ORIG='I2a, original pre-registered definition'
OLD=['R0','R1LS','R1LMMSE','R3','R5_LS','R5c_LS','CRC_LS','R5_LMMSE','R5c_LMMSE','CRC_LMMSE']
GATE=[g+'_'+v for v in('LS','LMMSE') for g in('G1','G1q','G2','H5','H5c')]
EXT=['%s_%s'%(n,v) for v in('LS','LMMSE') for n in['tau%.2f'%t for t in TAUS]+['OR','AND']]; R=OLD+GATE+EXT; B=1000
CFG={16224:(0,0),14976:(1,0),13728:(2,0),8112:(0,1),7488:(1,1),6864:(2,1)}
def grid(d):
    g={q['scenario']:[float(v) for v in q['snrs'].split()] for q in csv.DictReader(open(os.path.join(d,'campaign_grid.csv')))}; a=os.path.join(d,'campaign_grid_added.csv')
    for q in (csv.DictReader(open(a)) if os.path.exists(a) else []): g[q['scenario']]=sorted(set(g[q['scenario']])|{float(v) for v in q['snrs'].split()})
    return g
def bracket(s,b):
    for i in range(len(s)-1):
        if b[i]>.1>=b[i+1]: return i
    return None
def cross(s,b):
    i=bracket(s,b)
    if i is None: return None
    g=math.log10 if b[i+1]>0 else (lambda x:x)
    return s[i]+(g(.1)-g(b[i]))/(g(b[i+1])-g(b[i]))*(s[i+1]-s[i])
def ci(x):
    y=sorted(v for v in x if v is not None); return (y[int(.025*len(y))],y[int(.975*len(y))-1]) if len(y)>=.95*B else (None,None)
rows=[]; DEV=[]
for sub,label in(('',None),('drift',None),('I2a_original',ORIG)):
    d=os.path.join(L,sub); c=os.path.join(d,'campaign'); G=grid(d); pub={q['scenario']:q for q in csv.DictReader(open(os.path.join(c,'crossings_bootstrap.csv')))}
    H=defaultdict(lambda:defaultdict(int)); H3=defaultdict(lambda:defaultdict(int)); Q=defaultdict(lambda:np.zeros((len(EXT),3)))
    for f in glob.glob(os.path.join(c,'campaign_*_snr*.csv')):
        for q in csv.DictReader(open(f)):
            e0,ea,eb,e3=(int(q['crcErr_'+r]) for r in OLD[:4]); ap,qp=CFG[int(q['G'])]; fd=float(q['doppler_est']); g=ap not in(0,1)
            t=((not math.isnan(fd)) and round(fd,6)>500) or round(float(q['delay_est_ns']),6)>300; old=[e0,ea,eb,e3]; ga=[]; ex=[]; m=[]
            for v,e1 in(('LS',ea),('LMMSE',eb)):
                dd=float(q['d_'+v]); a=dd>.05; b=int(q['nS_'+v])>0 and not float(q['vote_'+v])>.5; pick=lambda u:e1 if u else e3
                old+=[pick(a),pick(b),e1&e3]; ga+=[pick(g),pick(g or bool(qp)),pick(g or t),pick(g or a),pick(g or b)]
                for u in[dd>x for x in TAUS]+[a and b,a or b]: ex.append(pick(u)); m.append((u,u and e1 and not e3,(not u) and e3 and not e1))
            k=(q['scenario'],float(q['snr_dB'])); o=tuple(old+ga); H[k][o]+=1; H3[k][o+tuple(ex)]+=1; Q[k]+=m
    order=defaultdict(list)
    for k,h in H.items():
        for o in h:
            if o[:10] not in order[k]: order[k].append(o[:10])
    r1=np.random.default_rng(20261218); r2=np.random.default_rng(20261219); r3=np.random.default_rng(20261221)
    for sc,g in G.items():
        assert all(sum(H[sc,s].values())==2000 for s in g); M=[]; M2=[]
        for s in g:
            h=H[sc,s]; ks=order[sc,s]; w=[sum(x for o,x in h.items() if o[:10]==k) for k in ks]; D=r1.multinomial(2000,np.array(w)/2000,size=B); tot=np.zeros((B,len(R))); old2=np.zeros((B,10))
            for j,k in enumerate(ks):
                sub2=[(o,x) for o,x in h.items() if o[:10]==k]; D2=r2.multinomial(D[:,j],np.array([x for _,x in sub2])/w[j]); old2+=D2@np.array([o[10:] for o,_ in sub2])/2000
                for i,(o,x) in enumerate(sub2):
                    s3=[(p,y) for p,y in H3[sc,s].items() if p[:20]==o]; D3=r3.multinomial(D2[:,i],np.array([y for _,y in s3])/x); tot+=D3@np.array([p for p,_ in s3])
            M.append(tot/2000); M2.append(np.hstack([(tot/2000)[:,:10],old2]))
        bler=[[sum(x*o[i] for o,x in H3[sc,s].items())/2000 for s in g] for i in range(len(R))]; est=[cross(g,b) for b in bler]
        bs=[[cross(g,[float(a[t,i]) for a in M]) for i in range(len(R))] for t in range(B)]
        # Published gate-rule intervals summed fractions group by group, so a resampled BLER of exactly 10% could become
        # 0.1 + 1e-17 and count as above 10%. old2 repeats that sum to prove the draws are identical; the new tables use
        # exact counts. The effect on the published intervals is recorded in DEV.
        bp=[[cross(g,[float(a[t,i]) for a in M2]) for i in range(20)] for t in range(B)]
        for i in range(20):
            p=pub[sc]; lo,hi=ci([b[i] for b in bp]) if est[i] is not None else (None,None)
            if est[i] is not None:
                l2,h2=ci([b[i] for b in bs])
                for e_,x,y in(('lo',lo,l2),('hi',hi,h2)):
                    if x is not None and y is not None and abs(x-y)>1e-9: DEV.append((label or sc,R[i],e_,x,y))
            for x,y in((est[i],p[R[i]]),(lo,p[R[i]+'_lo']),(hi,p[R[i]+'_hi'])): assert (x is None and y=='') or abs(x-float(y))<1e-9,(sc,R[i],x,y)
        for i,n in enumerate(EXT,20):
            rule,v=n.split('_'); b=bracket(g,bler[i]); ok=b is not None and g[b+1]-g[b]<=.5+1e-9; e=est[i] if ok else None
            at=min(g,key=lambda s:abs(s-e)) if ok else (g[b+1] if b is not None else g[-1]); u=Q[sc,at][i-20]/2000
            full='' if not ok else int(all(any(abs(z/2-y)<1e-9 for y in g) for z in range(math.ceil(2*(e-2)),math.floor(2*(e+2))+1)))
            lo,hi=ci([x[i] for x in bs]) if ok else (None,None)
            row=dict(scenario=label or sc,fallback=v,rule=rule,snr_at_10pct=e,lo95=lo,hi95=hi,bracket_low=g[b] if b is not None else None,bracket_high=g[b+1] if b is not None else None,window_complete=full,
                     operating_snr=at,has_crossing=int(ok),BLER_at_operating=bler[i][g.index(at)],rollback=u[0],harmfulRollback=u[1],falseTrust=u[2])
            for nm,j in(('R3',3),('G1',R.index('G1_'+v)),('R1',1 if v=='LS' else 2),('R5',R.index('R5_'+v)),('R5c',R.index('R5c_'+v))):
                z=ok and est[j] is not None; dl=ci([x[j]-x[i] if None not in(x[i],x[j]) else None for x in bs]) if z else (None,None)
                row['gain_over_'+nm]=est[j]-e if z else None; row['gain_over_'+nm+'_lo'],row['gain_over_'+nm+'_hi']=dl
            rows.append(row)
for f,sel in(('summary_tau.csv',lambda r:r['rule'].startswith('tau')),('summary_ensemble.csv',lambda r:not r['rule'].startswith('tau'))):
    x=[dict(r) for r in rows if sel(r)]
    if 'tau.' in f:
        x=[dict([(('tau',float(r[k][3:])) if k=='rule' else (k,r[k])) for k in r if 'R5c' not in k]) for r in x]
    with open(os.path.join(OUT,f),'w',newline='') as h: w=csv.DictWriter(h,x[0].keys()); w.writeheader(); w.writerows(x)
    print(f,len(x),'rows; scenarios',len({r['scenario'] for r in x}),'; with crossing',sum(r['has_crossing'] for r in x),'; bracket wider than 0.5 dB',sum(r['bracket_low'] is not None and not r['has_crossing'] for r in x),'; window incomplete',sum(r['window_complete']==0 for r in x))
print('all published crossings and intervals reproduced exactly')
print('published gate intervals affected by the 10%% rounding: %d of %d limits, largest %.4f dB'%(len(DEV),2*31*10,max([abs(d[3]-d[4]) for d in DEV]+[0]))); print('changed at 2 decimals:',[(d[0],d[1],d[2],'%.2f -> %.2f'%d[3:]) for d in DEV if '%.2f'%d[3]!='%.2f'%d[4]])
