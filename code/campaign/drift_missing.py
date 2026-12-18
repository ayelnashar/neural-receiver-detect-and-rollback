"""SNR points missing from the +/-2 dB windows of the final crossings (scenarios 23 to 30), all rules."""
import csv,math,os
from drift_report import X,G,root
out=[]
for q in X:
    s=q['scenario']; need=set()
    for k in [c for c in q if c!='scenario' and not c.endswith(('_lo','_hi')) and '-' not in c]:
        if q[k]: c=float(q[k]); need|={i/2 for i in range(math.ceil(2*(c-2)),math.floor(2*(c+2))+1)}
    m=sorted(need-G[s])
    if m: out.append((s,' '.join('%g'%v for v in m)))
print(out or 'all windows complete')
f=os.path.join(root,'campaign_grid_added.csv')
if out and not os.path.exists(f):
    w=csv.writer(open(f,'w',newline='')); w.writerow(['scenario','snrs']); w.writerows(out)
