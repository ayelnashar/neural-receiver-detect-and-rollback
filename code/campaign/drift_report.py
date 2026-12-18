import csv,os
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','results','lenovo','drift')
rd=lambda f:list(csv.DictReader(open(os.path.join(root,f))))
X=rd('campaign/crossings_bootstrap.csv'); P={(q['scenario'],float(q['snr_dB']),q['rule']):q for q in rd('campaign/summary_points.csv')}
O={(q['scenario'],q['rule']):q for q in rd('campaign/summary_operating.csv')}
ORIG='I2a, original pre-registered definition'      # script v3, results/lenovo/I2a_original; records call it I2a
_o=lambda f:[dict(q,scenario=ORIG) for q in rd('../I2a_original/campaign/'+f)]
_i=[q['scenario'] for q in X].index('I2a'); X[_i:_i]=_o('crossings_bootstrap.csv')
P.update({(q['scenario'],float(q['snr_dB']),q['rule']):q for q in _o('summary_points.csv')}); O.update({(q['scenario'],q['rule']):q for q in _o('summary_operating.csv')})
G={}
for s,x,_ in P: G.setdefault(s,set()).add(x)
R=['R0','R1LS','R1LMMSE','R3','R5_LS','R5c_LS','CRC_LS','G2_LS','R5_LMMSE','R5c_LMMSE','CRC_LMMSE','G2_LMMSE']
z=lambda v:('%.2f'%float(v)).replace('-0.00','0.00') if v else '--'
if __name__=='__main__':
    for q in X:
        s=q['scenario']; a,b=min(G[s]),max(G[s]); print('\n',s,'grid',a,b)
        for k in R:
            if q[k]: print('   %-10s %s [%s, %s]  gain over G1 %s [%s, %s]  window short low %.2f high %.2f'%(k,z(q[k]),z(q[k+'_lo']),z(q[k+'_hi']),z(q.get('R3-'+k)),z(q.get('R3-'+k+'_lo')),z(q.get('R3-'+k+'_hi')),max(0,a-float(q[k])+2),max(0,float(q[k])+2-max(x for x in G[s] if x<30 or len(G[s])==3))))
            else: print('   %-10s none; BLER'%k,' '.join('%g:%.3f'%(x,float(P[s,x,k]['BLER'])) for x in sorted(G[s]) if x in(18,24,30) or x==a))
        for k in R:
            v=[(x,float(P[s,x,k]['BLER'])) for x in sorted(G[s])]; n=sum((v[i][1]>.1)!=(v[i+1][1]>.1) for i in range(len(v)-1))
            if n>1: print('   several crossings',k,v)
        gaps=[(x,y) for x,y in zip(sorted(G[s]),sorted(G[s])[1:]) if y-x>.5 and len(G[s])>3]
        if gaps: print('   grid gaps',gaps)
