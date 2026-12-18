% Points added after the planned campaign so that the +/-2 dB rule holds for the FINAL
% crossings, not only the coarse ones. C6 goes to 21 dB because R1-LS had no crossing up to 17.5 dB.
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); L=fullfile(root,'results','lenovo'); o=fullfile(L,'campaign');
A={"C6",[9.5 18:.5:21];"C2",12.5;"C3",7;"chan_TDLC",13;"dmrs_0",8;"dmrs_2",11.5;"dop_50",7.5;"ds_1000ns",6.5;"mod_QPSK",5.5};
G=table; for k=1:size(A,1), G=[G;table(A{k,1},string(strjoin(compose("%g",A{k,2})," ")),'VariableNames',{'scenario','snrs'})]; end %#ok<AGROW>
writetable(G,fullfile(L,'campaign_grid_added.csv')); t=tic;
for k=1:size(A,1), campaign_run(Scenarios=A{k,1},SNRs=A{k,2},Seeds=1:10,OutDir=o,Workers=18); end
P=campaign_analyze(o); assert(all(P.slots==2000)&&height(unique(P(:,1:2)))==250); fprintf('ADDED POINTS COMPLETE %.0f s\n',toc(t));
