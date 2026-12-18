"""Collects all final Lenovo results in one Excel file. Values are copied from the summary files, nothing is recalculated."""
import csv,math,os,re,zipfile
from xml.sax.saxutils import escape
B=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); L=os.path.join(B,'results','lenovo'); out=os.path.join(B,'reports','all_results.xlsx')
rd=lambda f:list(csv.DictReader(open(os.path.join(L,f),encoding='utf-8-sig')))
def num(v):
    if v in('','NaN','nan',None): return None
    try: x=float(v)
    except ValueError: return v
    return x if math.isfinite(x) else None
NORM,HEAD,TITLE,WRAP,D2,P1,BOLD,D3=range(8)   # cell styles
col=lambda i:(col(i//26-1) if i>=26 else '')+chr(65+i%26)
S=[]
def sheet(name,rows,widths,freeze=None,filt=None): S.append((name,rows,widths,freeze,filt))
def cell(r,c,v):
    st=NORM
    if isinstance(v,tuple): v,st=v
    if v is None: return ''
    a='%s%d'%(col(c),r+1)
    if isinstance(v,(int,float)): return '<c r="%s" s="%d"><v>%r</v></c>'%(a,st,v)
    return '<c r="%s" s="%d" t="inlineStr"><is><t xml:space="preserve">%s</t></is></c>'%(a,st,escape(str(v)))
H=lambda names:[(n,HEAD) for n in names]
def table(name,note,head,rows,widths,nfreeze=1):
    sheet(name,[[(note,NORM)],H(head)]+rows,widths,(nfreeze,2),(1,len(rows)+1,len(head)))

base='CDL-C, 300 ns, 5 Hz, 16-QAM, 1 additional DMRS'
desc=dict(baseline='Baseline: '+base,chan_CDLB='Channel CDL-B',chan_CDLD='Channel CDL-D',chan_TDLB='Channel TDL-B',chan_TDLC='Channel TDL-C',chan_TDLD='Channel TDL-D',chan_TDLE='Channel TDL-E',
 dop_50='Doppler 50 Hz',dop_200='Doppler 200 Hz',dop_500='Doppler 500 Hz',mod_QPSK='QPSK',dmrs_0='No additional DMRS',dmrs_2='2 additional DMRS',ds_30ns='Delay spread 30 ns',ds_100ns='Delay spread 100 ns',ds_1000ns='Delay spread 1000 ns',
 C1='2 additional DMRS + 500 Hz',C2='2 additional DMRS + 200 Hz',C3='500 Hz + 1000 ns',C4='QPSK + 500 Hz',C5='TDL-E + 200 Hz',C6='500 Hz + 30 ns',
 I1a='Hidden: frequency offset 300 Hz',I1b='Hidden: frequency offset 750 Hz',I2aO='Hidden: early by 0.5 CP; default window position, 18-sample phase ramp left (script v3)',I2a='Hidden, amended by A1: window 0.25 CP earlier than default (script v4)',I2b='Hidden: window 0.25 CP past the CP end (0.75 CP after default)',
 I3a='Hidden: phase noise, 200 Hz linewidth',I3b='Hidden: phase noise, 1 kHz linewidth',I4a='Hidden: interference on 6 PRBs, SIR 10 dB',I4b='Hidden: interference on 6 PRBs, SIR 0 dB')
ORIG='I2a, original pre-registered definition'; desc={(ORIG if k=='I2aO' else k):v for k,v in desc.items()}
order={k:i for i,k in enumerate(desc)}
def both(f):
    r=[(s,q) for s,d in(('1-22','campaign'),('Option B','drift/campaign')) for q in rd(d+'/'+f)]
    r+=[('Option B',dict(q,scenario=ORIG)) for q in rd('I2a_original/campaign/'+f)]
    return sorted(r,key=lambda t:order[t[1]['scenario']])
R=['R0','R1LS','R1LMMSE','R3']+[a+'_'+b for b in('LS','LMMSE') for a in('R5','R5c','G1','G1q','G2','H5','H5c','CRC')]
nice=lambda r:r.replace('R1LS','R1-LS').replace('R1LMMSE','R1-LMMSE').replace('_LS',' (LS)').replace('_LMMSE',' (LMMSE)')
X=both('crossings_bootstrap.csv'); PT=both('summary_points.csv'); assert len(X)==31 and len(PT)==20*342

# 1 start
T=[[('Neural receiver detect-and-rollback: all results from the Lenovo PC',TITLE)],[('Status 18 December 2026. 728,000 simulated slots (scenarios 1-22: 500,000; Option B: 146,000; original I2a: 38,000; p_cw run: 44,000), 2000 slots per SNR point, 10 seeds.',WRAP)],[],[('Main findings',BOLD)]]
for a in ['The paper\'s code carries failed blocks into later slots, because the decoder memory is never cleared. Read section A in the sheet "Report".',
 'R3 is clearly better than R1-LMMSE only at 500 Hz Doppler with 16-QAM: by 2.52 dB (dop_500), 0.97 dB (C3) and 4.90 dB (C6). With QPSK it is worse by 0.69 dB.',
 'R3 never reaches 10% BLER with 2 additional DMRS (dmrs_2, C1, C2).',
 'Scenarios 1-22: output-based rules gain at most 0.05 dB over the simple configuration rule G1.',
 'Option B with the amended I2a: an output-based rule beats G1 in 6 of 32 combinations. In the five with LMMSE fallback, R1-LMMSE alone is better than the rule.',
 'Option B with the original I2a instead: 8 of 32. There R3 fails (BLER about 98%) and all four rules work, but they follow R1 and add at most 0.02 dB to it. These four count only under amendment A4.',
 'Option B: R3 never reaches 10% BLER in the original I2a, I1b, I2b, I3a, I3b and I4b. R1-LMMSE works only in the original I2a and I2b among these.',
 'p_cw: with 2 additional DMRS, 7.23% of the coded bits of R3 are confidently wrong on average over 12 to 18 dB, against 0.21 to 0.27% for R1. The baseline has no plateau: p_cw of R3 falls from 0.516% to 0.004%.',
 'Tau sweep: no single tau works everywhere. From 0.10, R5 fails with 2 additional DMRS; up to 0.05, it gives up most of the gain of R3 at 500 Hz. The OR ensemble avoids both, but is not better than R5c overall.',
 'Latency: overlapping R5 costs +33% in mean latency over R3 alone (39.9 against 30.0 ms). The "<5% overhead" claim is not supported.']: T.append([('- '+a,WRAP)])
T+=[[],[('Must be disclosed in the paper',BOLD)]]
for a in ['Amendments A1, A2 and A4 of Option B were made after the first coarse scan had been opened and reported. They are not "pre-result".',
 'A1 rested on an incorrect reading of script v3 and changed the outcome of I2a. Both versions are reported. The full run of the original version was decided after its scan and the v4 results had been seen.',
 'SNR points added after the planned results were seen: 16 in scenarios 1-22, 4 in Option B and 2 in the original I2a.','Intervals are not corrected for the number of comparisons.','In Option B, R0 is not an upper bound: it does not know about the impairments.']: T.append([('- '+a,WRAP)])
T+=[[],[('Sheets',BOLD)]]
idx=len(T)
for a in ['SNR at 10%: the main table, 30 scenarios plus the original I2a, 20 receivers and rules','SNR intervals: the same values with 95% bootstrap intervals','Gains: paired differences in dB with 95% bootstrap intervals','Option B answer: the pre-registered question, per scenario and rule',
 'BLER all points: BLER, Wilson interval, rollback, harmful rollback, false trust at every SNR','Operating points: rollback rate at the SNR point nearest 10% BLER','G2 tests: how often the Doppler and delay tests trigger','Channel NMSE: estimation error of LS and LMMSE',
 'p_cw: confidently wrong bits','Tau sweep and Ensembles: offline results for all scenarios','Latency: statistics of every timing run in ms','Coarse scans: early scans with 200 slots per point, only for choosing the SNR points','Report: the full text report','Pre-registration: rules, amendments and times for Option B','p_cw and tau specification: fixed before those results existed']: T.append([('- '+a,WRAP)])
T+=[[],[('Names',BOLD)]]
for a in ['R0: perfect channel knowledge. R1-LS and R1-LMMSE: classical receivers. R3: neural receiver.','R5, R5c: choose R1 or R3 from the receiver outputs. CRC: uses whichever decodes; upper bound. (LS) and (LMMSE) name the R1 used as fallback.',
 'G1, G1q: choose from the known configuration. G2: G1 plus Doppler and delay tests. H5, H5c: G1 combined with R5 or R5c.','Empty cell: the value does not exist, for example because 10% BLER is not reached in the tested range.']: T.append([('- '+a,WRAP)])
T+=[[],[('Option B script: campaign_run.m v4, SHA-256 6c721b198a61697acb53e1df833bcd936bca372d290b81bdc9b6d121e2a6f742. Scenarios 1-22 ran with v2 (48b5440e...); v4 gives identical results in the bit-for-bit check. The original I2a ran with v3 (06e05061...), the p_cw run with v5 (9e3a2f73...).',WRAP)],
 [('The per-slot records (728,000 rows) are not in this file. They are in results/lenovo: campaign, drift/campaign, I2a_original/campaign and pcw/campaign.',WRAP)]]
sheet('Start here',T,[125])
# 2 crossings
table('SNR at 10%','SNR in dB where BLER is 10%. Lower is better. "none" = not reached in the tested range. Scenarios change only what is named; everything else is the baseline.',['Scenario','Setting']+[nice(r) for r in R],
 [[q['scenario'],desc[q['scenario']]]+[(num(q[r]),D2) if num(q[r]) is not None else 'none' for r in R] for _,q in X],[38,78]+[12]*20,2)
table('SNR intervals','SNR in dB at 10% BLER with the 95% bootstrap interval (1000 resamples).',['Scenario','Receiver or rule','SNR at 10% BLER (dB)','Low 95%','High 95%'],
 [[q['scenario'],nice(r)]+[(num(q[r+x]),D2) if num(q[r+x]) is not None else ('none' if x=='' else None) for x in('','_lo','_hi')] for _,q in X for r in R],[38,20,22,12,12])
pairs=[c for c in X[0][1] if '-' in c and not c.endswith(('_lo','_hi'))]
g=[[q['scenario'],nice(c.split('-')[1]),nice(c.split('-')[0])]+[(num(q[c+x]),D2) for x in('','_lo','_hi')] for _,q in X for c in pairs if num(q[c]) is not None]
table('Gains','Gain in dB at 10% BLER: positive means the receiver in column B needs less SNR than the one in column C. Only pairs where both reach 10%.',['Scenario','Receiver or rule','Compared with','Gain (dB)','Low 95%','High 95%'],g,[38,20,20,12,12,12])
# 3 question
rows=[]
for s,q in X:
    if s!='Option B': continue
    i=q['scenario']
    for r in ['R5_LS','R5c_LS','R5_LMMSE','R5c_LMMSE','CRC_LS','CRC_LMMSE']:
        a,b=num(q[r]),num(q['R3']); lo,hi=num(q['R3-'+r+'_lo']),num(q['R3-'+r+'_hi'])
        if a is None: t='No: the rule does not reach 10%' if b is not None else 'No: neither reaches 10%'
        elif b is None: t='Yes: G1 does not reach 10% (amendment A4)'
        else: t='Yes: interval above zero' if lo>1e-9 else('No: worse than G1' if hi<-1e-9 else 'No: no clear difference')
        rows.append([i,desc[i],nice(r)+(' upper bound' if 'CRC' in r else ''),(t,BOLD if t[0]=='Y' else NORM),(a,D2),(b,D2),(num(q['R3-'+r]) if b is not None else None,D2),(lo if b is not None else None,D2),(hi if b is not None else None,D2)])
assert sum(r[3][0][0]=='Y' and 'CRC' not in r[2] for r in rows)==10
table('Option B answer','Does an output-based rule reach 10% BLER at a lower SNR than G1? G1 equals R3 here. Use either I2a row set, not both, when counting. H5 and H5c equal R5 and R5c. CRC is not a candidate but the upper bound.',['Scenario','Impairment','Rule','Answer','Rule: SNR at 10% (dB)','G1: SNR at 10% (dB)','Gain (dB)','Low 95%','High 95%'],rows,[38,78,24,42,22,21,11,11,11])
# 4 points
def pts(q): return [(num(q['snr_dB']),NORM),nice(q['rule']),int(q['slots'])]+[(num(q[k]),D3) for k in('BLER','lo95','hi95')]+[(num(q[k]),P1) for k in('rollback','harmfulRollback','falseTrust')]
ph=['Scenario','SNR (dB)','Receiver or rule','Slots','BLER','Low 95% (Wilson)','High 95% (Wilson)','Rollback','Harmful rollback','False trust']; pw=[38,10,20,9,10,17,17,11,17,12]
table('BLER all points','Every SNR point of the final campaigns, 2000 slots each. Use the filter arrows to pick a scenario or receiver. Rollback = share of slots that use R1.',ph,[[q['scenario']]+pts(q) for _,q in PT],pw)
OP=both('summary_operating.csv')
table('Operating points','SNR point nearest to 10% BLER of each receiver or rule, with its rollback rate there.',['Scenario','Receiver or rule','SNR at 10% BLER (dB)','SNR point used (dB)','Rollback rate'],[[q['scenario'],nice(q['rule']),(num(q['snr_at_10pct']),D2),num(q['rollback_snr']),(num(q['rollback_rate']),P1)] for _,q in OP],[38,20,22,21,14])
table('G2 tests','Share of slots in which the G2 channel tests trigger.',['Scenario','SNR (dB)','Slots','Doppler test','Delay test','Either'],[[q['scenario'],num(q['snr_dB']),int(q['slots'])]+[(num(q[k]),P1) for k in('dopplerTest','delayTest','either')] for _,q in both('summary_g2_tests.csv')],[38,10,9,14,12,10])
table('Channel NMSE','Channel estimation error in dB; lower is better. Difference = LMMSE minus LS.',['Scenario','SNR (dB)','Slots','LS mean (dB)','LMMSE mean (dB)','Difference (dB)','LS median (dB)','LMMSE median (dB)','Slots where LMMSE is worse'],[[q['scenario'],num(q['snr_dB']),int(q['slots'])]+[(num(q[k]),D2) for k in('nmse_LS_dB','nmse_LMMSE_dB','diff_dB','median_LS_dB','median_LMMSE_dB')]+[(num(q['slotsWorse']),P1)] for _,q in both('summary_nmse.csv')],[38,10,9,14,17,16,16,19,28])
PCT4=8; PCT1=5
table('p_cw','Share of coded bits with |LLR| > ln 4 and the wrong sign, 95% bootstrap interval over slots. The mean over 12 to 18 dB is a plateau only in a loose sense for dmrs_2, and not at all for the baseline.',['Scenario','SNR (dB)','Receiver','Slots','p_cw','Low 95%','High 95%','Raw bit error rate','BLER'],
 [[q['scenario'],num(q['snr_dB']) if q['snr_dB'][0]!='p' else 'mean 12 to 18',nice(q['receiver']),int(q['slots'])]+[(num(q[k]),PCT4) for k in('p_cw','lo95','hi95','rawBER')]+[(num(q['BLER']),D3)] for q in rd('pcw/summary_pcw.csv')],[12,15,14,9,11,11,11,18,10])
def sweep(name,f,key,refs,note):
    table(name,note,['Scenario','Fallback',key[0].upper()+key[1:],'SNR at 10% BLER (dB)','Low 95%','High 95%','2 dB window complete','Operating SNR (dB)','BLER there','Rollback','Harmful rollback','False trust']+[x for r in refs for x in('Gain over '+r+' (dB)','Low 95%','High 95%')],
     [[q['scenario'],nice(q['fallback']).strip(),num(q[key]),(num(q['snr_at_10pct']),D2) if q['snr_at_10pct'] else 'none',(num(q['lo95']),D2),(num(q['hi95']),D2),{'1':'yes','0':'no','':None}[q['window_complete']],num(q['operating_snr']),(num(q['BLER_at_operating']),D3)]+[(num(q[k]),P1) for k in('rollback','harmfulRollback','falseTrust')]+[(num(q['gain_over_'+r+e]),D2) for r in refs for e in('','_lo','_hi')] for q in rd('tau_ensemble/'+f)],[38,11,10,21,10,10,13,14,11,11,11,11]+[13,10,10]*len(refs),3)
sweep('Tau sweep','summary_tau.csv','tau',['R3','G1','R1','R5'],'R5 uses R1 if the disagreement is above tau. Gains are paired; positive means the rule needs less SNR. R1 is the own fallback receiver, R5 is tau 0.05. Without a crossing, the operating values are at the highest simulated SNR.')
sweep('Ensembles','summary_ensemble.csv','rule',['R3','G1','R1','R5','R5c'],'OR trusts R3 if R5 or R5c trusts it, AND only if both do (tau 0.05). Gains as in the tau sweep.')
# 5 latency
runs=[('single_mixed_subset_n100','FINAL: mixed order, 100 repetitions'),('single_blocked_n100','Separate loops, 100 repetitions'),('pools_blocked_n100','Process pools, separate loops, 100 repetitions'),('single_mixed_subset_n30','Mixed order, 30 repetitions (replaced by the final run)'),('single_mixed_n100','UNSTABLE, not used for conclusions'),('single_mixed_n30','UNSTABLE, not used for conclusions')]
lh=list(rd('L1_latency/stats_single_blocked_n100.csv')[0]); rows=[]
for f,d in runs:
    for q in rd('L1_latency/stats_%s.csv'%f): rows.append([d]+[(num(q[k]),D2) if isinstance(num(q[k]),float) else num(q[k]) for k in lh])
table('Latency','Measured latency. Overlapping pipelines were timed as a whole, never taken as max(R1, R3). Item names are explained in section 3 of the report.',['Run']+lh,rows,[54,22]+[12]*(len(lh)-1),2)
# 6 scans
rows=[]
for f,d in(('coarse','Scenarios 1-22'),('drift/coarse_v3_kept','Option B, kept'),('drift/coarse_v4','Option B, repeated with v4'),('I2a_original/coarse','Option B, original I2a (v3)'),('drift_v3_superseded/coarse','Option B, first scan (v3)')):
    for q in rd(f+'/summary_points.csv'):
        if 'first' in d and q['scenario'] not in('I4a','I4b'): continue
        if 'original' in d: q['scenario']=ORIG
        rows.append([d+(': replaced by amendment A2, not used' if 'first' in d else ''),q['scenario']]+pts(q))
table('Coarse scans','Only for choosing the SNR points, 200 slots each. Not results for the paper. The first v3 scan of I4a and I4b should be disclosed.',['Scan']+ph,rows,[64]+pw,2)
# 7 texts
strip=lambda t:re.sub(r'\*\*|`','',t)
for n,f in(('Report','lenovo_report.md'),('Pre-registration','preregistration_option_B.md'),('p_cw and tau specification','prespecification_pcw_tau.md')):
    rows=[]; prev=False
    for l in open(os.path.join(B,'reports',f),encoding='utf-8').read().split('\n'):
        if l.startswith('|'):
            if re.fullmatch(r'[|\-: ]+',l) and '-' in l: continue
            rows.append([(strip(c.strip()),NORM if prev else HEAD) for c in l.strip().strip('|').split('|')]); prev=True; continue
        prev=False; m=re.match(r'#+ ',l)
        rows.append([(strip(l[m.end():]),TITLE if l.startswith('# ') else BOLD)] if m else [(strip(l),WRAP)] if l.strip() else [])
    sheet(n,rows,[40]+[22]*10)

def xml(name,rows,widths,freeze,filt):
    x=['<?xml version="1.0" encoding="UTF-8" standalone="yes"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetPr><pageSetUpPr fitToPage="1"/></sheetPr><sheetViews><sheetView showGridLines="%d" workbookViewId="0"%s>'%(filt is not None,' tabSelected="1"' if name=='Start here' else '')]
    if freeze: x.append('<pane xSplit="%d" ySplit="%d" topLeftCell="%s%d" activePane="bottomRight" state="frozen"/>'%(freeze[0],freeze[1],col(freeze[0]),freeze[1]+1))
    x.append('</sheetView></sheetViews><sheetFormatPr defaultRowHeight="14"/><cols>'+''.join('<col min="%d" max="%d" width="%g" customWidth="1"/>'%(i+1,i+1,w) for i,w in enumerate(widths))+'</cols><sheetData>')
    merge=[]
    for r,row in enumerate(rows):
        ht=''
        if not filt and len(row)==1 and row[0][1]==WRAP:
            W=widths[0] if len(widths)==1 else sum(widths[:6]); n=max(1,math.ceil(len(row[0][0])*1.08/W)); ht=' ht="%d" customHeight="1"'%(14*n+1)
            if len(widths)>1: merge.append('A%d:F%d'%(r+1,r+1))
        if filt and r==1: ht=' ht="30" customHeight="1"'
        x.append('<row r="%d"%s>'%(r+1,ht)+''.join(cell(r,c,v) for c,v in enumerate(row))+'</row>')
    x.append('</sheetData>')
    if filt: x.append('<autoFilter ref="A2:%s%d"/>'%(col(filt[2]-1),filt[1]+1))
    if merge: x.append('<mergeCells count="%d">'%len(merge)+''.join('<mergeCell ref="%s"/>'%m for m in merge)+'</mergeCells>')
    x.append('<pageSetup orientation="landscape" fitToWidth="1" fitToHeight="0"/><ignoredErrors><ignoredError sqref="A1:AZ9999" numberStoredAsText="1"/></ignoredErrors></worksheet>'); return ''.join(x)
F='<font>%s<sz val="%d"/>%s<name val="Arial"/></font>'
xf=lambda n,f,fi,al='':'<xf numFmtId="%d" fontId="%d" fillId="%d" borderId="0" xfId="0" applyNumberFormat="1" applyFont="1" applyFill="1"%s'%(n,f,fi,' applyAlignment="1"><alignment %s/></xf>'%al if al else '/>')
styles='<?xml version="1.0" encoding="UTF-8" standalone="yes"?><styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><numFmts count="3"><numFmt numFmtId="172" formatCode="0.000%"/><numFmt numFmtId="170" formatCode="0.000"/><numFmt numFmtId="171" formatCode="0.0%"/></numFmts><fonts count="4">'+F%('',10,'')+F%('<b/>',10,'<color rgb="FFFFFFFF"/>')+F%('<b/>',15,'')+F%('<b/>',10,'')+'</fonts><fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FF1F3864"/><bgColor indexed="64"/></patternFill></fill></fills><borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="9">'+xf(0,0,0)+xf(0,1,2,'vertical="center" wrapText="1"')+xf(0,2,0)+xf(0,0,0,'vertical="top" wrapText="1"')+xf(2,0,0)+xf(171,0,0)+xf(0,3,0)+xf(170,0,0)+xf(172,0,0)+'</cellXfs></styleSheet>'
ns='http://schemas.openxmlformats.org/'; hd='<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
names=''.join('<definedName name="_xlnm._FilterDatabase" localSheetId="%d" hidden="1">\'%s\'!$A$2:$%s$%d</definedName>'%(i,s[0],col(s[4][2]-1),s[4][1]+1) for i,s in enumerate(S) if s[4])
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
    z.writestr('[Content_Types].xml',hd+'<Types xmlns="'+ns+'package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'+''.join('<Override PartName="/xl/worksheets/sheet%d.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'%(i+1) for i in range(len(S)))+'</Types>')
    z.writestr('_rels/.rels',hd+'<Relationships xmlns="'+ns+'package/2006/relationships"><Relationship Id="rId1" Type="'+ns+'officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>')
    z.writestr('xl/workbook.xml',hd+'<workbook xmlns="'+ns+'spreadsheetml/2006/main" xmlns:r="'+ns+'officeDocument/2006/relationships"><sheets>'+''.join('<sheet name="%s" sheetId="%d" r:id="rId%d"/>'%(s[0],i+1,i+1) for i,s in enumerate(S))+'</sheets><definedNames>'+names+'</definedNames></workbook>')
    z.writestr('xl/_rels/workbook.xml.rels',hd+'<Relationships xmlns="'+ns+'package/2006/relationships">'+''.join('<Relationship Id="rId%d" Type="%sofficeDocument/2006/relationships/worksheet" Target="worksheets/sheet%d.xml"/>'%(i+1,ns,i+1) for i in range(len(S)))+'<Relationship Id="rId%d" Type="%sofficeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>'%(len(S)+1,ns))
    z.writestr('xl/styles.xml',styles)
    for i,s in enumerate(S): z.writestr('xl/worksheets/sheet%d.xml'%(i+1),xml(*s))
print(os.path.getsize(out),[(s[0],len(s[1])) for s in S])
