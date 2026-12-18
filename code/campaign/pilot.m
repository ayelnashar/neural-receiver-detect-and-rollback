% L3 pilot: one scenario, three SNR points, one seed; then a timing-only load test.
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); o=fullfile(root,'results','lenovo','pilot');
f=campaign_run(Scenarios="baseline",SNRs=[6 10 14],Seeds=1,OutDir=o,Workers=3);
for k=1:3, T=readtable(f(k),'TextType','string'); r5=T.crcErr_R3; b=T.d_LS>.05; r5(b)=T.crcErr_R1LS(b); r5c=T.crcErr_R3; c=T.nS_LS>0&T.vote_LS<=.5; r5c(c)=T.crcErr_R1LS(c);
 fprintf('%g dB BLER: R0 %.3f  R1-LS %.3f  R1-LMMSE %.3f  R3 %.3f  R5 %.3f  R5c %.3f | rollback R5 %.1f%% R5c %.1f%% | slot ms median %.0f p95 %.0f\n',T.snr_dB(1),mean(T.crcErr_R0),mean(T.crcErr_R1LS),mean(T.crcErr_R1LMMSE),mean(T.crcErr_R3),mean(r5),mean(r5c),100*mean(b),100*mean(c),median(T.slot_ms),prctile(T.slot_ms,95)); end
V=readtable(fullfile(root,'results','lenovo','verify','campaign_baseline_snr+10.0_seed01_n200.csv'),'TextType','string'); T=readtable(f(2),'TextType','string');
n=setdiff(V.Properties.VariableNames,{'scenario','machine','slot_ms'}); fprintf('same as verified version: %d\n',isequaln(V(:,n),T(:,n)));
for w=[12 18]   % timing only, records discarded
 d=tempname; g=campaign_run(Scenarios="baseline",SNRs=[6 10 14],Seeds=101:(100+w/3),Slots=60,OutDir=d,Workers=w); m=zeros(1,w);
 for k=1:w, T=readtable(g(k)); m(k)=mean(T.slot_ms(11:50)); end
 fprintf('%d workers: mean slot %.0f ms, sustained %.1f slots/s\n',w,mean(m),sum(1000./m)); rmdir(d,'s');
end
