% T6: TBS and coded bits G for the original Paper 3 configuration.
% Uses the read-only COPY of the MathWorks example helpers.
E = fullfile(getenv('HOME'),'paper3_mac_check','originals','Documents','MATLAB', ...
    'Examples','R2025b','pre6g','AINativeFullyConvolutionalReceiverExample');
addpath(E);
out = fullfile(getenv('HOME'),'paper3_mac_check','work','t6_out.txt');
if isfile(out), delete(out); end
diary(out); diary on;

% sp0 exactly as in session4_full_benchmark.m lines 17-36
sp0 = struct();
sp0.TrainNow = false; sp0.UseParallel = false; sp0.NTrainSamples = 0;
sp0.CarrierFrequency = 3.5e9; sp0.SubcarrierSpacing = 15; sp0.NSizeGrid = 26; sp0.NCellID = 1;
sp0.ChannelModel = "CDL-C"; sp0.DelaySpread = 300e-9; sp0.MaximumDopplerShift = 5;
sp0.NumTxAnts = 1; sp0.NumRxAnts = 2;
sp0.ModulationType = "16QAM"; sp0.CodeRate = 658/1024;
sp0.DMRSAdditionalPosition = 1; sp0.DMRSConfigurationType = 1;
sp0.NFrames = 20; sp0.NumHARQProcesses = 1; sp0.PerfectChannelEstimator = false;

base = hGetAdditionalSystemParameters(sp0, DisplayParameterSummary=false);
fprintf('Default PUSCH DMRS after hGetAdditionalSystemParameters: AddPos=%d ConfigType=%d Length=%d CDMgroupsNoData=%d\n', ...
    base.PUSCH.DMRS.DMRSAdditionalPosition, base.PUSCH.DMRS.DMRSConfigurationType, ...
    base.PUSCH.DMRS.DMRSLength, base.PUSCH.DMRS.NumCDMGroupsWithoutData);
fprintf('TargetCodeRate=%.6f (=%d/1024)  XOverhead=%d  NumLayers=%d  PRBs=%d  NTxAnts=%d NRxAnts=%d\n', ...
    base.PUSCHExtension.TargetCodeRate, round(base.PUSCHExtension.TargetCodeRate*1024), ...
    base.PUSCHExtension.XOverhead, base.PUSCH.NumLayers, numel(base.PUSCH.PRBSet), base.NTxAnts, base.NRxAnts);

cases = {"16QAM",0; "16QAM",1; "16QAM",2; "QPSK",1};
fprintf('\n%-6s %-6s %8s %8s %6s %8s %8s\n','Mod','AddPos','NREPerPRB','Gd(REs)','Qm','G','TBS');
for i = 1:size(cases,1)
    p = base.PUSCH;
    p.Modulation = cases{i,1};                     % as in R5 scripts line 13 (PUSCH.Modulation = ModulationType)
    p.DMRS.DMRSAdditionalPosition = cases{i,2};    % as in R5 scripts line 16
    p.DMRS.DMRSConfigurationType  = 1;             % as in R5 scripts line 17 (baseline config type 1)
    c = base.Carrier; c.NSlot = 0;
    [~, info] = nrPUSCHIndices(c, p);
    tbs = nrTBS(p.Modulation, p.NumLayers, numel(p.PRBSet), info.NREPerPRB, ...
        base.PUSCHExtension.TargetCodeRate, base.PUSCHExtension.XOverhead);
    fprintf('%-6s %-6d %8d %8d %6d %8d %8d\n', p.Modulation, cases{i,2}, info.NREPerPRB, info.Gd, info.G/info.Gd, info.G, tbs);
end

% Session 5b latency script path: AddPos never copied into PUSCH
p = base.PUSCH; p.Modulation = "16QAM"; c = base.Carrier; c.NSlot = 0;
[~, info] = nrPUSCHIndices(c, p);
tbs = nrTBS(p.Modulation, 1, numel(p.PRBSet), info.NREPerPRB, base.PUSCHExtension.TargetCodeRate, base.PUSCHExtension.XOverhead);
fprintf('\nsession5b_latency_benchmark.m path (PUSCH from helper, AddPos not applied): AddPos=%d Gd=%d G=%d TBS=%d\n', ...
    p.DMRS.DMRSAdditionalPosition, info.Gd, info.G, tbs);
fprintf('nrPUSCHConfig default DMRSAdditionalPosition = %d\n', nrPUSCHConfig().DMRS.DMRSAdditionalPosition);

% Pretrained network metadata (read-only copy)
fprintf('\nDeepRx_2M.mat contents:\n'); whos('-file', fullfile(E,'DeepRx_2M.mat'))
diary off;
