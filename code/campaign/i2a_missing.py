import csv,math,os
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','results','lenovo','I2a_original'); q=next(csv.DictReader(open(os.path.join(D,'campaign','crossings_bootstrap.csv'))))
G={float(r['snr_dB']) for r in csv.DictReader(open(os.path.join(D,'campaign','summary_points.csv')))}; need=set()
for k in q:
    if k!='scenario' and not k.endswith(('_lo','_hi')) and '-' not in k:
        print(k,q[k] and '%.3f [%.3f, %.3f]'%tuple(float(q[k+x]) for x in('','_lo','_hi')))
        if q[k]: need|={i/2 for i in range(math.ceil(2*(float(q[k])-2)),math.floor(2*(float(q[k])+2))+1)}
m=sorted(need-G); print('missing from the windows:',m or 'none'); f=os.path.join(D,'campaign_grid_added.csv')
if m and not os.path.exists(f): open(f,'w',newline='\n').write('scenario,snrs\nI2a,%s\n'%' '.join('%g'%v for v in m))
