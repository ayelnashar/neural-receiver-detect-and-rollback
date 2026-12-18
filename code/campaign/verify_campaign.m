function verify_campaign(W)
% Checks campaign_run.m. Output goes to results/lenovo/verify.
here=fileparts(mfilename('fullpath')); root=fileparts(fileparts(here)); o=fullfile(root,'results','lenovo','verify');
rd=@(f)readtable(f,'TextType','string');
% 1. Paper mode must reproduce the earlier per-slot records of the paper code
f=campaign_run(Mode="paper",Scenarios=["baseline","dmrs_0"],SNRs=[4 6],OutDir=o,Workers=W);
q=load(fullfile(root,'results','lenovo','L0_repro','slot_d_baseline_dmrs_0.mat'));
for k=1:numel(f), T=rd(f(k)); a=q.A([q.A.id]==T.scenario(1)&[q.A.SNRIn]==T.snr_dB(1));
 fprintf('paper mode %s %g dB: max |d diff|=%g, BLER R0/R1/R3 = %.3f/%.3f/%.3f vs %.3f/%.3f/%.3f\n',T.scenario(1),T.snr_dB(1),max(abs(T.d_LS-a.d(:))), ...
  mean(T.crcErr_R0),mean(T.crcErr_R1LS),mean(T.crcErr_R3),a.BLER_R0,a.BLER_R1,a.BLER_R3); end
% 2. Independence: lag-1 correlation of the true channel gain on a fixed resource element
s=["baseline","chan_CDLD","chan_TDLB","chan_TDLD","dop_500"];
f=campaign_run(Scenarios=s,SNRs=10,OutDir=o,Workers=W); f=[f, campaign_run(Mode="paper",Scenarios=s,SNRs=10,OutDir=o,Workers=W)];
for k=1:numel(f), T=rd(f(k)); h=complex(T.hRef_re,T.hRef_im);
 c=@(x)abs(sum(x(2:end).*conj(x(1:end-1))))/sqrt(sum(abs(x(2:end)).^2)*sum(abs(x(1:end-1)).^2)); m=h-mean(h); p=abs(h).^2; p=p-mean(p);
 [~,n]=fileparts(f(k)); fprintf('%-38s lag-1 |corr|: gain %.3f, mean removed %.3f, power %.3f\n',n,c(h),c(m),c(p)); end
% 3. Serial and parallel must agree
a=campaign_run(Scenarios="baseline",SNRs=10,Slots=20,Workers=0,OutDir=fullfile(o,'serial')); b=campaign_run(Scenarios="baseline",SNRs=10,Slots=20,Workers=W,OutDir=fullfile(o,'parallel'));
A=rd(a); B=rd(b); v=setdiff(A.Properties.VariableNames,{'scenario','machine','scriptSHA','slot_ms','slotSeed'}); X=A{:,v}; Y=B{:,v};
fprintf('serial vs parallel: CRC equal=%d, largest relative difference=%g\n',isequal(A{:,startsWith(A.Properties.VariableNames,'crc')},B{:,startsWith(B.Properties.VariableNames,'crc')}),max(abs(X-Y)./max(abs(X),eps),[],'all'));
end
