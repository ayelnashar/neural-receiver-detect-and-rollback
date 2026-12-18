function L0c_check_paper(ids, snrIdx, nWorkers, resetSoft)
% Re-runs points of session4_full_benchmark.m with its own seeds (k*1000+s), 200 slots.
if nargin<4, resetSoft=false; end
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); c=fullfile(root,'code');
p={fullfile(c,'lenovo'),fullfile(c,'original'),fullfile(c,'mathworks_example_R2025b'),fullfile(c,'mathworks_example_R2026a')};
addpath(p{:});   % HARQEntity.m comes from the R2026a folder (same file timestamp in the MathWorks index is not verified)
q=load('C:\Users\yelna\OneDrive\Documents\Matlabfull\paper3_session2\R5_init.mat','netR3'); net=q.netR3;
b=struct('TrainNow',false,'CarrierFrequency',3.5e9,'SubcarrierSpacing',15,'NSizeGrid',26,'ModulationType',"16QAM",'CodeRate',658/1024,'NFrames',20,'PerfectChannelEstimator',false);
S={'baseline','chan_CDLB','chan_CDLD','chan_TDLB','chan_TDLC','chan_TDLD','chan_TDLE','dop_50','dop_200','dop_500','mod_QPSK','dmrs_0','dmrs_2','ds_30ns','ds_100ns','ds_1000ns'};
snr=-2:2:18; [I,J]=ndgrid(snrIdx,1:numel(ids)); I=I(:); J=J(:); R=cell(numel(I),1);
pp=gcp('nocreate'); if isempty(pp), parpool('Processes',nWorkers); end
tic
parfor n=1:numel(I)
  addpath(p{:}); id=ids{J(n)}; k=find(strcmp(S,id)); sp=b;
  rp=struct('ChannelModel',"CDL-C",'DelaySpread',300e-9,'MaxDopplerShift',5,'DMRSAddPos',1,'DMRSConfigType',1,'SNRIn',snr(I(n)));
  switch id
    case 'dmrs_2', rp.DMRSAddPos=2; case 'dmrs_0', rp.DMRSAddPos=0; case 'mod_QPSK', sp.ModulationType="QPSK";
    case 'dop_500', rp.MaxDopplerShift=500; case 'chan_TDLE', rp.ChannelModel="TDL-E"; case 'baseline'
    case 'ds_30ns', rp.DelaySpread=30e-9; case 'chan_CDLB', rp.ChannelModel="CDL-B";
    otherwise, error('not mapped');
  end
  t=tic; r=L0c_R5_gpu(sp,rp,'Net',net,'DisagreementThreshold',0.05,'Iteration',k*1000+I(n),'ResetSoft',resetSoft);
  r.id=string(id); r.seconds=toc(t); R{n}=r;
end
A=[R{:}]; save(fullfile(root,'results','lenovo','L0_repro',['slot_d_' strjoin(ids,'_') repmat('_reset',1,resetSoft) '.mat']),'A'); fprintf('G=%d TBS=%d\n',A(1).G,A(1).TBS);
for tau=[.05 .1 .15 .2 .25 .3], fprintf('tau %.2f mean rollback:',tau); for j=1:numel(ids), m=[A.id]==ids{j}; fprintf('  %s %.1f%%',ids{j},100*mean(arrayfun(@(x)mean(x.d>tau),A(m)))); end, fprintf('\n'); end
T=struct2table(rmfield(A,{'d','err','TBS','G'})); T=T(:,{'id','SNRIn','BLER_R0','BLER_R1','BLER_R3','BLER_R5','RollbackRate','seconds'}); disp(T); fprintf('wall %.0f s\n',toc);
o=fullfile(root,'results','lenovo','L0_repro'); writetable(T,fullfile(o,sprintf('paper_points_%s%s.csv',strjoin(ids,'_'),repmat('_reset',1,resetSoft))));
for j=1:numel(ids), x=T(T.id==ids{j},:); fprintf('%s SNR at 10%% BLER:',ids{j});
  for f={'BLER_R0','BLER_R1','BLER_R3','BLER_R5'}, fprintf('  %s=%.2f',f{1}(6:7),cross10(x.SNRIn,x.(f{1}))); end, fprintf('  mean rollback %.1f%%\n',100*mean(x.RollbackRate)); end
end
function v=cross10(s,b)   % same rule as interp_target in the paper's script
b=max(b,1e-4); v=NaN; if all(b>.1)||all(b<.1), return; end
for k=1:numel(b)-1
 if (b(k)-.1)*(b(k+1)-.1)<=0 && b(k)~=b(k+1), v=s(k)+(log10(.1)-log10(b(k)))*(s(k+1)-s(k))/(log10(b(k+1))-log10(b(k))); return; end
end
end
