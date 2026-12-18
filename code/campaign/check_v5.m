% v5 against v4: baseline, 10 dB, seed 1, 200 slots, all v4 columns except timing and hash. Run on a worker, as v4 was.
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); L=fullfile(root,'results','lenovo'); o=fullfile(L,'verify_v5');
campaign_run(Scenarios="baseline",SNRs=10,Seeds=1,OutDir=o,Workers=1); f='campaign_baseline_snr+10.0_seed01_n200.csv';
a=readtable(fullfile(o,f),'TextType','string','Delimiter',','); b=readtable(fullfile(L,'verify_v4',f),'TextType','string','Delimiter',',');
v=b.Properties.VariableNames; new=setdiff(a.Properties.VariableNames,v); n=setdiff(v,{'scriptSHA','slot_ms'}); assert(all(ismember(v,a.Properties.VariableNames))&&height(a)==200&&height(b)==200);
same=cellfun(@(c)isequaln(a.(c),b.(c)),n); fprintf('%s against %s: %d of %d v4 columns bit-identical; new columns: %s\n',a.scriptSHA{1}(1:8),b.scriptSHA{1}(1:8),sum(same),numel(n),strjoin(new,' ')); assert(all(same)&&numel(new)==3);
% plausibility of the new columns without printing them: a confidently wrong bit is also a wrong bit
for r=["R1LS","R1LMMSE","R3"], p=a.("p_cw_"+r); assert(all(p>=0&p<=a.("bitErr_"+r)./a.G)&&all(abs(p.*a.G-round(p.*a.G))<1e-6)); end, disp('0 <= p_cw <= raw bit error rate and p_cw*G is an integer in every slot')
