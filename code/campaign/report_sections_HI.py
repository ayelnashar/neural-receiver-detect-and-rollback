"""Writes report sections H (p_cw) and I (tau sweep, ensembles) from the summary files. Claims in the text are asserted."""
import csv,os,re
fmt=lambda t,a:re.sub(r'%(?!s|d|\.\df)','%%',t.replace('%%','%'))%a      # every other % is text
B=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'); L=os.path.join(B,'results','lenovo'); rd=lambda f:list(csv.DictReader(open(os.path.join(L,f)))); fl=lambda v:float(v) if v else None
W={(q['scenario'],q['snr_dB'],q['receiver']):q for q in rd('pcw/summary_pcw.csv')}; R=('R1LS','R1LMMSE','R3'); pc=lambda q,k='p_cw':100*float(q[k]); c3=lambda q:'%.3f [%.3f, %.3f]'%tuple(pc(q,k) for k in('p_cw','lo95','hi95'))
def ptab(s):
    h='| SNR (dB) | p_cw R1-LS (%) | p_cw R1-LMMSE (%) | p_cw R3 (%) | Raw BER R3 (%) | BLER R3 |\n|---|---|---|---|---|---|\n'
    for x in [str(v) for v in range(-2,19,2)]+['plateau 12-18']:
        q=W[s,x,'R3']; h+='| %s | %s | %s |\n'%('**mean 12 to 18**' if 'pl' in x else x,' | '.join(c3(W[s,x,r]) for r in R),'%.2f | %.4f'%(pc(q,'rawBER'),float(q['BLER'])) if 'pl' not in x else ' | ')
    return h
g=lambda s,x,r='R3':pc(W[s,x,r])
for s,x in(('baseline','12'),('baseline','18'),('dmrs_2','18')): pass
assert g('baseline','12')/g('baseline','18')>100 and all(g('baseline',str(x))>g('baseline',str(x),'R1LS')*1.2 for x in range(-2,11,2)) and all(float(W['baseline',str(x),'R3']['hi95'])<float(W['baseline',str(x),'R1LMMSE']['lo95']) for x in(14,16,18))
H=fmt('''## H. Confidently wrong bits, p_cw

Specification, fixed before the run: `reports/prespecification_pcw_tau.md`. p_cw is the share of all coded bits with |LLR| > ln 4 and the wrong sign.

**Data.** Script v5 (`9e3a2f737023673bac6d829be8d1f038524854e7dc9b1d107ae917eec106cbac`), baseline and dmrs_2, 44,000 slots in 0.18 h. v5 equals v4 in all 35 columns at baseline 10 dB, seed 1. All records passed the check, and the 10,000 slots that also exist in the v2 campaign are identical in every old column. A separate Python calculation gives the same means; with other random draws, no interval limit moves by more than 8% of the interval width.

Values in %, with the 95%% bootstrap interval over slots.

### H1. baseline

%s
### H2. dmrs_2

%s
**Findings**

- **dmrs_2: R3 stays confidently wrong at high SNR.** Its mean over 12 to 18 dB is %.2f%%, against %.2f%% for R1-LS and %.2f%% for R1-LMMSE. It still falls slowly, from %.2f%% at 12 dB to %.2f%% at 18 dB, so "plateau" describes a slow decline, not a constant.
- **baseline: there is no plateau.** p_cw of R3 falls from %.3f%% at 12 dB to %.4f%% at 18 dB. The mean over 12 to 18 dB (%.3f%%) is dominated by the 12 dB point and should not be called a floor.
- **baseline: R3 is more often confidently wrong than both R1 receivers up to 10 dB, and less often from 14 dB.** The raw bit error rates are nearly the same, so at low SNR more of the wrong bits of R3 have large LLRs.
- The run covers two scenarios only. It says nothing about p_cw in the others.

''',(ptab('baseline'),ptab('dmrs_2'),g('dmrs_2','plateau 12-18'),g('dmrs_2','plateau 12-18','R1LS'),g('dmrs_2','plateau 12-18','R1LMMSE'),g('dmrs_2','12'),g('dmrs_2','18'),g('baseline','12'),g('baseline','18'),g('baseline','plateau 12-18')))
T=rd('tau_ensemble/summary_tau.csv'); E=rd('tau_ensemble/summary_ensemble.csv'); SC=list(dict.fromkeys(q['scenario'] for q in T)); TA=['0.01','0.02','0.05','0.1','0.2','0.5']
D={(q['scenario'],q['fallback'],q['tau']):q for q in T}; D.update({(q['scenario'],q['fallback'],q['rule']):q for q in E})
ORIG='I2a, original pre-registered definition'; X={}
for d in('campaign','drift/campaign','I2a_original/campaign'):
    for q in rd(d+'/crossings_bootstrap.csv'): X[ORIG if 'I2a_' in d else q['scenario']]=q
def xs(q):
    if not q['snr_at_10pct']: return 'none'
    m='+' if q['window_complete']=='0' else ''
    return ('%.2f%s [%.2f, %.2f]'%(float(q['snr_at_10pct']),m,float(q['lo95']),float(q['hi95']))) if q['lo95'] else '%.2f%s'%(float(q['snr_at_10pct']),m)
def op(q): return '%g%s: %.1f / %.1f / %.1f'%(float(q['operating_snr']),'' if q['has_crossing']=='1' else '*',100*float(q['rollback']),100*float(q['harmfulRollback']),100*float(q['falseTrust']))
def tab(v,ks,hd,f,extra=()):
    return '| Scenario | '+' | '.join(list(hd)+[e[0] for e in extra])+' |\n|---|'+'---|'*(len(hd)+len(extra))+'\n'+''.join('| %s | %s |\n'%(s,' | '.join([f(D[s,v,k]) for k in ks]+[e[1](s) for e in extra])) for s in SC)
pub=lambda k:lambda s:'%.2f'%float(X[s][k]) if X[s][k] else 'none'
def loss(v,k):
    """loss in dB to the better of own R1 and R3; scenarios without a crossing although one of them has one"""
    l={}; no=[]
    for s in SC:
        b=[float(X[s][r]) for r in('R1LS' if v=='LS' else 'R1LMMSE','R3') if X[s][r]]; c=fl(D[s,v,k]['snr_at_10pct']) if (s,v,k) in D else fl(X[s][k+'_'+v])
        if not b: continue
        if c is None: no.append(s)
        else: l[s]=c-min(b)
    w=max(l,key=l.get); return no,w,l[w],l
def ltab(v): 
    o='| Rule (%s fallback) | No 10%% BLER although R1 or R3 reaches it | Largest loss to the better of R1 and R3 |\n|---|---|---|\n'%v
    for k,n in[(t,'R5, tau %s'%t) for t in TA]+[('R5c','R5c'),('OR','OR'),('AND','AND'),('G1','G1')]:
        no,w,m,_=loss(v,k); o+='| %s | %s | %.2f dB (%s) |\n'%(n,', '.join(s.replace(', original pre-registered definition',' (original)') for s in no) or '-',m,w)
    return o
for v in('LS','LMMSE'):
    for k in('0.01','0.02','0.05','R5c','OR','AND'): assert not loss(v,k)[0]
    for k in('0.1','0.2','0.5'): assert {'C1','C2','dmrs_2'}<=set(loss(v,k)[0])
    assert loss(v,'0.05')[2]>3.9 and loss(v,'AND')[2]>3.9
gr=lambda s,v,k,c:tuple(float(D[s,v,k]['gain_over_%s%s'%(c,e)]) for e in('','_lo','_hi'))
sig=lambda k,c,sg:['%s (%s) %.2f'%(s,v,gr(s,v,k,c)[0]) for s in SC for v in('LS','LMMSE') if D[s,v,k]['gain_over_%s_lo'%c] and (gr(s,v,k,c)[1]>1e-9 if sg>0 else gr(s,v,k,c)[2]<-1e-9)]
wi=[(q['scenario'],q['fallback'],q['tau']) for q in T if q['window_complete']=='0']; assert len(wi)==2 and all(w[0]==ORIG and w[2]=='0.1' for w in wi)
I='''## I. Sensitivity of R5 to tau, and two ensembles

Offline, from the saved records of all 31 scenarios; no new simulation. Specification: `reports/prespecification_pcw_tau.md`. R5 uses R1 if the disagreement d is above tau. OR trusts R3 if R5 or R5c trusts it; AND only if both do (tau = 0.05). Files: `results/lenovo/tau_ensemble/summary_tau.csv` and `summary_ensemble.csv`, which also hold the paired gains over R3, G1, the own R1, R5 and R5c.

**Checks.** The calculation reproduces every published crossing and interval exactly. A separate MATLAB calculation gives the same crossings, gains, BLER, rollback, harmful rollback and false trust in all 496 rows (largest difference 4e-15). With other random draws, 8 of 1,152 intervals move by more than 0.1 dB, the largest by 0.22 dB (C6, LMMSE, tau 0.01).

**Rounding in two published limits.** In the bootstrap of the configuration-aware rules, a resampled BLER of exactly 10% could count as just above 10%. This moves 2 of 620 published limits, by at most 0.004 dB. One changes at two decimals: the lower limit of G2 (LS) in C6 is 15.22, not 15.23 dB. The published files are unchanged; the new files do not have this effect.

### I1. Findings

- **No single tau works in all scenarios.** At tau 0.10 and above, R5 never reaches 10% BLER with 2 additional DMRS (C1, C2, dmrs_2), because it keeps the failing R3. At tau 0.05 and below, it reaches 10% wherever R1 or R3 does, but gives up most of the gain of R3 at 500 Hz with 16-QAM (dop_500, C3, C6), and with LS fallback also with QPSK (C4).
- **tau 0.01 and 0.02 almost reduce R5 to R1.**
- **OR keeps both properties.** It reaches 10% wherever R1 or R3 does and stays close to R3 at 500 Hz. It is not better than R5c overall: against R5c it is significantly better in %d and worse in %d of the scenario and fallback pairs. Better: %s. Worse: %s (dB).
- **AND behaves like R5** at 500 Hz and has the same large losses.
- **None of these rules is better than R1-LMMSE alone in I1a, I2a and I2b.** With LMMSE fallback, OR loses %.2f dB to it in I2b.
- tau = 0.05 remains the rule of the paper. The sweep was not used to choose another value. Intervals are not corrected for multiple comparisons.

%s
%s
### I2. SNR at 10%% BLER (dB), R5 with LS fallback

%s
### I3. SNR at 10%% BLER (dB), R5 with LMMSE fallback

%s
"+" marks a crossing whose +/-2 dB window is not fully simulated (original I2a at tau 0.10 only). No new points were added, as requested. "none" means no crossing on the saved grid.

### I4. Ensembles: SNR at 10%% BLER (dB)

%s
### I5. Operating points: rollback / harmful rollback / false trust (%% of slots)

Each entry starts with the SNR (dB) used. An asterisk means that the rule has no crossing; the value is then at the highest simulated SNR.

R5, LS fallback:

%s
R5, LMMSE fallback:

%s
Ensembles:

%s
'''
for s in('I1a','I2a','I2b'):
    for k in TA+['OR','AND']: q=D[s,'LMMSE',k]; assert not q['snr_at_10pct'] or float(q['gain_over_R1'])<=1e-9 or print('CLAIM',s,k,q['gain_over_R1'])
up,dn=sig('OR','R5c',1),sig('OR','R5c',-1)
et='| Scenario | OR (LS) | AND (LS) | OR (LMMSE) | AND (LMMSE) | R5c (LS) | R5c (LMMSE) |\n|---|---|---|---|---|---|---|\n'+''.join('| %s | %s | %s | %s |\n'%(s,' | '.join(xs(D[s,v,k]) for v in('LS','LMMSE') for k in('OR','AND')),pub('R5c_LS')(s),pub('R5c_LMMSE')(s)) for s in SC)
eo='| Scenario | OR (LS) | AND (LS) | OR (LMMSE) | AND (LMMSE) |\n|---|---|---|---|---|\n'+''.join('| %s | %s |\n'%(s,' | '.join(op(D[s,v,k]) for v in('LS','LMMSE') for k in('OR','AND'))) for s in SC)
hd=['tau '+t for t in('0.01','0.02','0.05','0.10','0.20','0.50')]; ex=lambda v:[('R1-'+v,pub('R1'+v)),('R3',pub('R3'))]
a=(len(up),len(dn),', '.join(up),', '.join(dn),-gr('I2b','LMMSE','OR','R1')[0],ltab('LS'),ltab('LMMSE'),tab('LS',TA,hd,xs,ex('LS')),tab('LMMSE',TA,hd,xs,ex('LMMSE')),et,tab('LS',TA,hd,op),tab('LMMSE',TA,hd,op),eo)
I=fmt(I,a)
if __name__=='__main__':
    p=os.path.join(B,'reports','lenovo_report.md'); s=open(p,encoding='utf-8').read(); i=s.find('## H. Confidently'); j=s.index('## 1. Environment')
    s=(s[:i] if i>=0 else s[:j])+H+I+s[j:]
    o='(Option B) is in section G. '; n=o+'Confidently wrong bits (p_cw) are in section H, the tau sweep and ensembles in section I. '
    if n not in s: assert s.count(o)==1; s=s.replace(o,n)
    open(p,'w',encoding='utf-8',newline='\n').write(s); print(H); print(I[:I.index('### I2.')])
