"""Packs the results workbook, report, pre-registration and main tables into one zip and verifies it."""
import os,zipfile
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')); o='reports/all_results.zip'; L='results/lenovo/'
F={'all_results.xlsx':'reports/all_results.xlsx','lenovo_report.md':'reports/lenovo_report.md','preregistration_option_B.md':'reports/preregistration_option_B.md','SHA256SUMS':'code/campaign/SHA256SUMS','prespecification_pcw_tau.md':'reports/prespecification_pcw_tau.md','tables/summary_pcw.csv':L+'pcw/summary_pcw.csv','tables/summary_tau.csv':L+'tau_ensemble/summary_tau.csv','tables/summary_ensemble.csv':L+'tau_ensemble/summary_ensemble.csv'}
for n in('crossings_bootstrap','summary_points','summary_operating','summary_rollback','summary_g2_tests','summary_nmse'):
    for a,d in(('scenarios_1-22','campaign'),('option_B','drift/campaign'),('option_B_I2a_original_v3','I2a_original/campaign')): F['tables/%s/%s.csv'%(a,n)]=L+d+'/%s.csv'%n
for n in('stats','raw_ms'): F['tables/latency/%s_single_mixed_subset_n100.csv'%n]=L+'L1_latency/%s_single_mixed_subset_n100.csv'%n
with zipfile.ZipFile(o,'w',zipfile.ZIP_DEFLATED) as z:
    for a,p in F.items(): z.write(p,a)
z=zipfile.ZipFile(o); assert z.testzip() is None and all(z.read(a)==open(p,'rb').read() for a,p in F.items()); print(len(F),'files in the zip, identical to the originals')
