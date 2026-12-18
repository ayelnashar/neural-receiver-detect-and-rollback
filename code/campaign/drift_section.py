"""Writes report section G (Option B) from the drift summary files."""
import csv,os
from drift_report import X,P,O,G,root,ORIG
z=lambda v:('%.2f'%float(v)).replace('-0.00','0.00')
ci=lambda q,k:'%s [%s, %s]'%tuple(z(q[k+x]) for x in('','_lo','_hi')) if q[k] else 'none'
di=lambda q,k:'%s [%s, %s]'%tuple(z(q[k+x]) for x in('','_lo','_hi')) if q.get(k) and q[k+'_lo'] else 'n/a'
tab=lambda head,f:'| Scenario | '+' | '.join(head)+' |\n|---|'+'---|'*len(head)+'\n'+'\n'.join('| %s | %s |'%(q['scenario'],' | '.join(f(q))) for q in X)+'\n'
pb=lambda s,x,k:'%.3f [%.3f, %.3f]'%tuple(float(P[s,x,k][c]) for c in('BLER','lo95','hi95'))
yes=[]
def ans(q,k):
    if not q[k]: return 'no (no 10%)' if q['R3'] else 'no (neither reaches 10%)'
    if not q['R3']: yes.append((q['scenario'],k,'A4')); return '**YES** (A4: G1 fails)'
    lo=float(q['R3-'+k+'_lo']); hi=float(q['R3-'+k+'_hi'])
    if lo>1e-9: yes.append((q['scenario'],k,'interval')); return '**YES** %s'%di(q,'R3-'+k)
    return ('no, worse ' if hi<-1e-9 else 'no ')+di(q,'R3-'+k)
for q in X:      # claims used in the text
    for v in('LS','LMMSE'):
        assert q['G1_'+v]==q['R3']==q['G1q_'+v] and q['H5_'+v]==q['R5_'+v] and q['H5c_'+v]==q['R5c_'+v]
rules=['R5_LS','R5c_LS','R5_LMMSE','R5c_LMMSE']; hd=['R5 = H5 (LS)','R5c = H5c (LS)','R5 = H5 (LMMSE)','R5c = H5c (LMMSE)']
def crc(q,k):
    if not q[k]: return 'none'
    return di(q,'R3-'+k) if q['R3'] else 'reaches 10%% at %s'%z(q[k])
t1=tab(hd+['CRC (LS)','CRC (LMMSE)'],lambda q:[ans(q,k) for k in rules]+[crc(q,'CRC_LS'),crc(q,'CRC_LMMSE')])
t2=tab(['R0','R1-LS','R1-LMMSE','R3 = G1','R3 gain over R1-LS','R3 gain over R1-LMMSE'],lambda q:[ci(q,k) for k in('R0','R1LS','R1LMMSE','R3')]+[di(q,'R1LS-R3'),di(q,'R1LMMSE-R3')])
t3=tab(hd+['CRC (LS)','CRC (LMMSE)','G2 (LS)','G2 (LMMSE)'],lambda q:[ci(q,k) for k in rules+['CRC_LS','CRC_LMMSE','G2_LS','G2_LMMSE']])
nc=[q['scenario'] for q in X if not q['R3']]
t4='| Scenario | Rule | BLER at 30 dB [Wilson 95%] |\n|---|---|---|\n'+'\n'.join('| %s | %s | %s |'%(s,n,pb(s,30.0,k)) for s in nc for k,n in(('R1LS','R1-LS'),('R1LMMSE','R1-LMMSE'),('R3','R3 = G1'),('R5_LS','R5 (LS)'),('R5c_LS','R5c (LS)'),('R5_LMMSE','R5 (LMMSE)'),('R5c_LMMSE','R5c (LMMSE)'),('CRC_LS','CRC (LS)'),('CRC_LMMSE','CRC (LMMSE)')))+'\n'
def op(q,k):
    o=O[q['scenario'],k]; x=float(o['rollback_snr']) if o['rollback_snr'] not in('','NaN') else 30.0
    a=P[q['scenario'],x,k]; return '%g dB%s: %.1f / %.1f / %.1f'%((x,'' if q[k] else '*')+tuple(100*float(a[c]) for c in('rollback','harmfulRollback','falseTrust')))
t5=tab(hd+['G2 (LS)','G2 (LMMSE)'],lambda q:[op(q,k) for k in rules+['G2_LS','G2_LMMSE']])
t6=tab(['R1-LMMSE minus R5 (LMMSE)','R1-LMMSE minus R5c (LMMSE)','R1-LS minus R5 (LS)','R1-LS minus R5c (LS)'],lambda q:[di(q,'R1LMMSE-R5_LMMSE'),di(q,'R1LMMSE-R5c_LMMSE'),di(q,'R1LS-R5_LS'),di(q,'R1LS-R5c_LS')])
T=(t1,t2,t3,t4,t5,t6)
if __name__=='__main__':
    print(yes); print(t1); print(t2); print(t3); print(t4); print(t5); print(t6)
