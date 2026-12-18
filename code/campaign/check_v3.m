% v3 against v2: baseline, 10 dB, seed 1, 200 slots, run on a worker as in v2
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); L=fullfile(root,'results','lenovo'); rd=@(f)readtable(f,'TextType','string','Delimiter',',');
a=rd(campaign_run(Scenarios="baseline",SNRs=10,Workers=1,OutDir=fullfile(L,'verify_v3'))); b=rd(fullfile(L,'campaign','campaign_baseline_snr+10.0_seed01_n200.csv'));
assert(isequal(a.Properties.VariableNames,b.Properties.VariableNames)); n=setdiff(a.Properties.VariableNames,{'scriptSHA','slot_ms'}); same=cellfun(@(v)isequaln(a.(v),b.(v)),n);
fprintf('v3 against v2 campaign file: %d of %d columns bit-identical over %d rows\n',sum(same),numel(n),height(a)); assert(all(same));
