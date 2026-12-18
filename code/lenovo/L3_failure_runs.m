% P(fail) and P(fail | previous slot failed) from the per-slot records of the paper-mode reruns
o=fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'results','lenovo','L0_repro');
q=load(fullfile(o,'slot_d_baseline.mat')); r=load(fullfile(o,'slot_d_dop_500_ds_30ns.mat')); z=load(fullfile(o,'slot_d_baseline_dop_500_ds_30ns_reset.mat'));
F={[q.A r.A],z.A}; lab=["kept","cleared"]; rx=["R0","R1","R3","R5"]; T=table;
for j=1:2, for a=F{j}, e=a.err~=0; assert(size(e,1)==200&&size(e,2)==4);
 for k=1:4, p=e(1:end-1,k); n=e(2:end,k); d=diff([0;e(:,k);0]); run=find(d<0)-find(d>0);
  T=[T;table(a.id,a.SNRIn,lab(j),rx(k),sum(e(:,k)),mean(e(:,k)),sum(p),sum(p&n),sum(p&n)/sum(p),sum(~p&n)/sum(~p),max([run;0]),'VariableNames',{'scenario','snr_dB','buffer','receiver','fails','Pfail','nPrevFail','nBothFail','Pfail_prevFail','Pfail_prevPass','longestRun'})]; %#ok<AGROW>
 end, end, end
writetable(T,fullfile(o,'failure_runs.csv'));
G=groupsummary(T(T.snr_dB>=4,:),{'scenario','buffer','receiver'},'sum',{'fails','nPrevFail','nBothFail'}); G.Pfail=G.sum_fails./(200*G.GroupCount); G.Pcond=G.sum_nBothFail./G.sum_nPrevFail; disp(G(:,[1:3 8 9]));
disp(T(T.receiver~="R5"&((T.scenario=="baseline"&T.snr_dB==6)|(T.scenario=="dop_500"&ismember(T.snr_dB,[10 14]))|(T.scenario=="ds_30ns"&ismember(T.snr_dB,[12 14]))),:));
