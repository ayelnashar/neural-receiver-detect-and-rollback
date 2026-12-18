% Coarse scan: 22 scenarios x 11 SNRs x 200 slots. Uses seed index 99, which the
% full campaign (seeds 1 to 10) never uses, so the SNR grid is not chosen from its data.
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); o=fullfile(root,'results','lenovo','coarse');
ids=["baseline","chan_CDLB","chan_CDLD","chan_TDLB","chan_TDLC","chan_TDLD","chan_TDLE","dop_50","dop_200","dop_500","mod_QPSK","dmrs_0","dmrs_2","ds_30ns","ds_100ns","ds_1000ns","C1","C2","C3","C4","C5","C6"];
campaign_run(Scenarios=ids,SNRs=-2:2:18,Seeds=99,OutDir=o,Workers=18);
[P,O,N]=campaign_analyze(o); assert(height(N)==242&&all(N.slots==200));
