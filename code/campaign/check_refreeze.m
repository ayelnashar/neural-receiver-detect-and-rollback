% After re-freezing: 200 baseline records against the previous version, and CPU against GPU
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); L=fullfile(root,'results','lenovo');
a=campaign_run(Scenarios="baseline",SNRs=10,OutDir=fullfile(L,'verify_v2'));
b=campaign_run(Scenarios="baseline",SNRs=10,UseGPU=false,OutDir=fullfile(L,'L2_cpu'));
old=readtable(fullfile(L,'pilot','campaign_baseline_snr+10.0_seed01_n200.csv'),'TextType','string'); A=readtable(a,'TextType','string'); B=readtable(b,'TextType','string');
w=campaign_run(Scenarios="baseline",SNRs=10,Workers=1,OutDir=fullfile(L,'verify_v2_worker')); W=readtable(w,'TextType','string');  % v1 pilot ran on a worker
n=setdiff(A.Properties.VariableNames,{'scriptSHA','slot_ms','gpu'});
for q={'worker (as in the v1 pilot)',W; 'serial',A}.'
 X=q{2}; bad=n(~cellfun(@(v)isequaln(X.(v),old.(v)),n)); rel=0; for v=bad, rel=max([rel;abs(X.(v{1})-old.(v{1}))./max(abs(old.(v{1})),eps)]); end
 fprintf('v2 %s against v1: %d of %d data columns exactly equal over %d rows; differing: %s; largest relative difference %g\n',q{1},numel(n)-numel(bad),numel(n),height(X),strjoin(bad,', '),rel);
end
for c=["R0","R1LS","R1LMMSE","R3"], fprintf('%s: CRC differences GPU vs CPU %d of %d; coded-bit error count differs in %d slots\n',c,sum(A.("crcErr_"+c)~=B.("crcErr_"+c)),height(A),sum(A.("bitErr_"+c)~=B.("bitErr_"+c))); end
for c=["d_LS","vote_LS","d_LMMSE","vote_LMMSE"], x=A.(c); y=B.(c); fprintf('%s: differs in %d slots, max |diff| %g\n',c,sum(~(x==y|(isnan(x)&isnan(y)))),max(abs(x-y))); end
fprintf('R5 decisions differing: LS %d, LMMSE %d; R5c: LS %d, LMMSE %d\n',sum((A.d_LS>.05)~=(B.d_LS>.05)),sum((A.d_LMMSE>.05)~=(B.d_LMMSE>.05)),sum((A.vote_LS>.5)~=(B.vote_LS>.5)),sum((A.vote_LMMSE>.5)~=(B.vote_LMMSE>.5)));
fprintf('median slot ms: GPU %.0f, CPU %.0f\n',median(A.slot_ms),median(B.slot_ms));
