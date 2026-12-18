"""Are the slots of the original (v3) and amended (v4) I2a paired? Compares all common SNR points and seeds."""
import csv,glob,os
from collections import Counter
L=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','results','lenovo'); A=os.path.join(L,'I2a_original','campaign'); B=os.path.join(L,'drift','campaign')
same=['scenarioIdx','snr_dB','snrIdx','seedIdx','slotIdx','slotSeed','doppler_true','nvar_perfect','TBS','G','hRef_re','hRef_im']
n=0; d=Counter(); sh=[Counter(),Counter()]; pts=set()
for f in glob.glob(os.path.join(A,'campaign_I2a_snr*.csv')):
    for q in csv.DictReader(open(f)): sh[0][q['imp_shift']]+=1
    g=os.path.join(B,os.path.basename(f))
    if not os.path.exists(g): continue
    for x,y in zip(csv.DictReader(open(f)),csv.DictReader(open(g)),strict=True):
        n+=1; pts.add(float(x['snr_dB'])); sh[1][y['imp_shift']]+=1; d.update(k for k in same if x[k]!=y[k])
print('paired slots',n,'at SNR',sorted(pts)); print('columns that must match, number of differences:',dict(d) or 'none'); print('timing shift in samples: original',dict(sh[0]),' amended',dict(sh[1]))
