% Points added after the planned drift campaign to complete the +/-2 dB windows (list: drift_missing.py)
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); D=fullfile(root,'results','lenovo','drift'); G=split(readlines(fullfile(D,'campaign_grid_added.csv'),'EmptyLineRule','skip'),',');
for k=2:size(G,1), campaign_run(Scenarios=G(k,1),SNRs=str2double(split(strtrim(G(k,2)))).',Seeds=1:10,OutDir=fullfile(D,'campaign'),Workers=18); end
P=campaign_analyze(fullfile(D,'campaign')); assert(all(P.slots==2000)); disp('ADDED POINTS COMPLETE');
