"""One-time update of report section G: the original I2a (script v3) next to the amended I2a."""
import re
from drift_section import T,yes,X,P,ORIG
t=dict(zip(('gain','cross','sel','b30','roll','own'),T))
am=[y for y in yes if y[0]!=ORIG]; og=[y for y in yes if y[0]==ORIG]; assert len(am)==6 and len(og)==4 and all(y[2]=='A4' for y in og)
q=next(q for q in X if q['scenario']==ORIG)
lo3=min(float(r['BLER']) for (s,x,k),r in P.items() if s==ORIG and k=='R3'); assert lo3>=.975
assert q['R5_LMMSE']==q['R1LMMSE'] and q['R5_LS']==q['R1LS']
assert float(q['R1LS-R5c_LS_lo'])>0 and float(q['R1LMMSE-R5c_LMMSE_lo'])<0<=float(q['R1LMMSE-R5c_LMMSE_hi'])+1e-9
p='../../reports/lenovo_report.md'; s=open(p,encoding='utf-8').read(); a=s.index('## G. Option B'); b=s.index('## 1. Environment'); g=s[a:b]; assert ORIG not in g
def sub(x,y):
    global g
    assert g.count(x)==1,x; g=g.replace(x,y)
def tabrep(sec,new,n=0):
    global g
    i=g.index(sec); m=list(re.finditer(r'(?:^\|.*\n)+',g[i:],re.M))[n]; assert g[i+m.start():].split('\n')[0]==new.split('\n')[0],sec; g=g[:i+m.start()]+new+g[i+m.end():]
tabrep('### G2.',t['gain']); tabrep('### G2.',t['own'],1); tabrep('### G3.',t['cross']); tabrep('### G3.',t['sel'],1); tabrep('### G4.',t['b30']); tabrep('### G5.',t['roll'])
sub('| I2a | Window 0.25 CP (9 samples) earlier than the default |','| '+ORIG+' | Early by 0.5 CP, counted from the end of the CP: window at the default position, 18-sample phase ramp left uncorrected |\n| I2a (amended by A1) | Window 0.25 CP (9 samples) earlier than the default, 9-sample phase ramp left uncorrected |')
sub('**R0 is not an upper bound here.**','''**"'''+ORIG+'''"** ran with script v3 unchanged (`06e05061be39471f88541d35eeb9ba2324a3bb844b931d505a6e29a82386a429`): 19 SNR points, 38,000 further slots, all passing the same checks. Its scenario index and seeds are those of I2a. At the 9 common SNR points (7 to 11 dB, 18,000 slots) seeds, channel reference, noise variance and block size are identical in both versions. Its coarse scan was repeated and equals the first v3 scan in every slot.

**R0 is not an upper bound here.**''')
i=g.index('- **The amendment changed the outcome of I2a.**'); j=g.index('\n',i)
g=g[:i]+'''- **A1 rested on an incorrect reading of the v3 implementation.** A1 said that I2a equals the default window and is not an impairment. Only the window position is the same; v3 left its 18-sample phase ramp uncorrected. Both versions are reported.
- **The amendment changed the outcome of I2a.** R3 fails with the original definition and works with the amended one.
- The full campaign of the original definition was decided after its coarse scan and the v4 results had been seen. Added points: 30 dB, because R3 has no crossing (A4); then 11 and 18.5 dB, to complete the +/-2 dB windows. The last two changed no crossing.'''+g[j:]
i=g.index('**Answer: yes in 6 of 32'); j=g.index('**But in all five LMMSE cases')
g=g[:i]+'''**Answer with the amended I2a (script v4): yes in 6 of 32 combinations of scenario and rule, in I1a, I2a and I2b.** Three have an interval above zero (0.08 to 0.24 dB), and three count under A4 (I2b). Five of the six use LMMSE fallback.

**Answer with the original I2a instead: yes in 8 of 32.** All four rules reach 10% BLER there and G1 does not. These four count only under A4; no interval can be computed, and under the rule written before the runs (Part 2, item 9) they are "G1 fails, rule reaches 10%", reported separately.

The intervals are not corrected for the number of comparisons.

**In the original I2a, the rules follow R1 and add little or nothing to it.** R5 has the same crossing as its own R1. R5c gains 0.02 dB over R1-LS (interval 0.00 to 0.07, lower end just above zero) and has no significant difference to R1-LMMSE. The benefit is protection from a failing R3.

'''+g[j:]
sub('**But in all five LMMSE cases, R1-LMMSE alone is better than the rule**','**In the five LMMSE cases of I1a, the amended I2a and I2b, R1-LMMSE alone is better than the rule**')
sub('The sixth case, R5 (LS) in I2b,','R5 (LS) in I2b'); sub('R5c (LS) is worse than G1 in I2a.','R5c (LS) is worse than G1 in the amended I2a.')
sub('- No 10% crossing up to 30 dB: I1b, I2b, I3a, I3b and I4b.\n','- No 10%% crossing up to 30 dB: the original I2a, I1b, I2b, I3a, I3b and I4b.\n- Original I2a: R3 has a BLER of at least %.3f at every SNR, while R1-LMMSE reaches 10%% at %.2f dB and R1-LS at %.2f dB.\n'%(lo3,float(q['R1LMMSE']),float(q['R1LS'])))
sub('- I1a and I2a: R3 works','- I1a and the amended I2a: R3 works')
g2=[(P[ORIG,30.0,k]['BLER'],P[ORIG,30.0,k]['rollback']) for k in('R3','G2_LS','G2_LMMSE')]; print('R3 and G2 at 30 dB',g2); assert g2[0][0]==g2[1][0]==g2[2][0]
sub('G2 equals G1 in I1a, I2a, I2b and I4a','G2 equals G1 in I1a, both versions of I2a, I2b and I4a')
sub('Files in `results/lenovo/drift/campaign/`:','Files in `results/lenovo/drift/campaign/`, and in `results/lenovo/I2a_original/campaign/` for the original I2a:')
open(p,'w',encoding='utf-8',newline='\n').write(s[:a]+g+s[b:])
for k in t: print('\n'.join(l for l in t[k].split('\n') if 'I2a' in l))
print({k:P[ORIG,x,k]['rollback'] for x in(9.0,20.5) for k in('R5_LS','R5c_LS','R5_LMMSE','R5c_LMMSE')})
