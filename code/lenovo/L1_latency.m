function L1_latency(group, nReps, warmupReps, order, skip)
% order 'blocked': each item runs as its own contiguous loop of warmup+timed reps.
% order 'mixed'  : all items in a new random order within every repetition.
% skip: item names to leave out (diagnostics).
% group 'single': client-only items, no worker processes exist.
% group 'pools' : pool-based items, with R3only and R5_serial repeated as controls.
% L1: component, serial and MEASURED concurrent latency. Every total is one tic/toc
% around the whole pipeline; nothing is computed by adding or taking a maximum.
if nargin<2, nReps=100; end
if nargin<3, warmupReps=10; end
if nargin<4, order='blocked'; end
if nargin<5, skip={}; end
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
out = fullfile(root,'results','lenovo','L1_latency'); if ~isfolder(out), mkdir(out); end
addpath(fileparts(mfilename('fullpath')), fullfile(root,'code','original'));
netFile = 'C:\Users\yelna\OneDrive\Documents\Matlabfull\paper3_session2\R5_init.mat';
gpu = gpuDevice; q = load(netFile,'netR3'); netR3 = q.netR3;
V = L1_slot();   % original slot, seed 42
Xfeat=V.Xfeat; Xfeat_gpu=V.Xfeat_gpu; trBlk=V.trBlk;
S=rmfield(V,{'Xfeat','Xfeat_gpu','trBlk'});
Xcpu = dlarray(Xfeat,'SSCB');
Sg=S; Sg.rx=gpuArray(S.rx); Sg.dSym=gpuArray(S.dSym);
dec = makeDec(S); dec2 = makeDec(S);
bg = backgroundPool; pp = [];
if strcmp(group,'pools'), delete(gcp('nocreate')); pp = parpool('Processes',2); end

% Reference outputs, then try each optional capability once and log failures.
l1 = fR1(S); l3 = r3fin(S, predict(netR3,Xfeat_gpu), gpu);
fprintf('disagreement d = %.4f, LLR length %d\n', mean((l1<0)~=(l3<0)), numel(l1));
names = {'R1_CPU','R1_GPU','R3_GPU','R3_CPU','det_R5','det_R5c','LDPC_CPU','LDPC_GPU', ...
 'R3only','R5_serial','R5c_serial','R5_async','R5c_async','R5_bg','R5c_bg', ...
 'R5_proc2','R5c_proc2','R5_procR1','R5c_procR1', ...
 'dec2_serial','dec2_bg','dec2_proc','CRC_serial','CRC_async_serialdec','CRC_async_procdec'};
isPool = contains(names,{'_bg','_proc'});
if strcmp(group,'single'), names = names(~isPool); else, names = names(isPool | ismember(names,{'R1_CPU','R3only','R5_serial','dec2_serial'})); end
names = names(~ismember(names,skip));
ok = true(1,numel(names)); msg = strings(1,numel(names)); refs = cell(1,numel(names));
for k=1:numel(names)
    try, [~,refs{k}] = once(names{k}); catch e, ok(k)=false; msg(k)=deep(e); end
    fprintf('%-20s %s %s\n', names{k}, string(ok(k)), msg(k));
end
for k = find(ok)      % pipelines must deliver the transmitted block
    if isstruct(refs{k}), fprintf('%-20s CRC err=%d, bits correct=%d\n', names{k}, refs{k}.err, isequal(refs{k}.tb(:),trBlk(:))); end
end
run1 = find(ok); N = nReps+warmupReps; T = nan(N,numel(names)); parts = nan(N,3);
ord = RandStream('Threefry','Seed',43);   % random order within each repetition
if strcmp(order,'blocked')
    seq = [repelem(run1(randperm(ord,numel(run1))),N); repmat(1:N,1,numel(run1))];
else
    seq = zeros(2,0);
    for r=1:N, seq=[seq, [run1(randperm(ord,numel(run1))); r*ones(1,numel(run1))]]; end %#ok<AGROW>
end
blockOrder = names(unique(seq(1,:),'stable')); fprintf('First-run order: %s\n', strjoin(blockOrder,', '));
for j=1:size(seq,2)
    k=seq(1,j); r=seq(2,j);
    [T(r,k),o] = once(names{k});
    if strcmp(names{k},'R5_async'), parts(r,:) = o.parts; end
end
T = 1000*T(warmupReps+1:end,:); parts = 1000*parts(warmupReps+1:end,:);
raw = array2table(T,'VariableNames',names);
partsT = array2table(parts,'VariableNames',{'R3_launch_return','R1_during','R3_wait_gather'});
st = table(names', mean(T)', median(T)', std(T)', prctile(T,95)', min(T)', max(T)', ok', msg', ...
   'VariableNames',{'item','mean','median','std','p95','min','max','ran','error'});
disp(st(:,1:8)); disp(varfun(@median,partsT));
env = struct('gpu',gpu.Name,'driver',gpu.GraphicsDriverVersion,'matlab',version,'threads',maxNumCompThreads, ...
   'bgWorkers',bg.NumWorkers,'nReps',nReps,'warmup',warmupReps,'slotSeed',42,'orderSeed',43,'order',order,'blockOrder',strjoin(blockOrder,','),'date',char(datetime('now')));
disp(env); tag = sprintf('%s_%s%s_n%d',group,order,repmat('_subset',1,~isempty(skip)),nReps);
writetable(raw,fullfile(out,['raw_ms_' tag '.csv'])); writetable(partsT,fullfile(out,['async_parts_ms_' tag '.csv']));
writetable(st,fullfile(out,['stats_' tag '.csv'])); save(fullfile(out,['L1_' tag '.mat']),'raw','partsT','st','env');

    function [t,o] = once(n)
        o = []; wait(gpu);
        switch n
        case 'R1_CPU', tic; a=fR1(S); t=toc; o=a;
        case 'R1_GPU', tic; a=fR1(Sg); wait(gpu); t=toc; o=a; assert(isa(a,'gpuArray'),'output not on GPU');
        case 'R3_GPU', tic; a=r3fin(S,predict(netR3,Xfeat_gpu),gpu); t=toc; o=a;
        case 'R3_CPU', tic; a=r3fin(S,predict(netR3,Xcpu),[]); t=toc; o=a;
        case 'det_R5', tic; a=det5(l1,l3); t=toc; o=a;
        case 'det_R5c', tic; a=det5c(l1,l3); t=toc; o=a;
        case 'LDPC_CPU', tic; o=fdec(dec,S,l3); t=toc;
        case 'LDPC_GPU', g=gpuArray(l3); wait(gpu); tic; o=fdec(dec2,S,g); wait(gpu); t=toc;
        case 'R3only', tic; a=r3fin(S,predict(netR3,Xfeat_gpu),gpu); o=fdec(dec,S,a); t=toc;
        case {'R5_serial','R5c_serial'}
            tic; a=fR1(S); b=r3fin(S,predict(netR3,Xfeat_gpu),gpu); o=fdec(dec,S,pick(n,a,b)); t=toc;
        case {'R5_async','R5c_async'}
            t0=tic; y=predict(netR3,Xfeat_gpu); p1=toc(t0); a=fR1(S); p2=toc(t0);
            b=r3fin(S,y,gpu); p3=toc(t0); o=fdec(dec,S,pick(n,a,b)); t=toc(t0); o.parts=[p1 p2-p1 p3-p2];
        case {'R5_bg','R5c_bg'}
            tic; f=parfeval(bg,@fR1,1,S); b=r3fin(S,predict(netR3,Xfeat_gpu),gpu); a=fetchOutputs(f);
            o=fdec(dec,S,pick(n,a,b)); t=toc;
        case {'R5_proc2','R5c_proc2'}
            tic; f1=parfeval(pp,@fR1,1,S); f3=parfeval(pp,@wR3,1,S,Xfeat,netFile);
            a=fetchOutputs(f1); b=fetchOutputs(f3); o=fdec(dec,S,pick(n,a,b)); t=toc;
        case {'R5_procR1','R5c_procR1'}
            tic; f=parfeval(pp,@fR1,1,S); b=r3fin(S,predict(netR3,Xfeat_gpu),gpu); a=fetchOutputs(f);
            o=fdec(dec,S,pick(n,a,b)); t=toc;
        case 'dec2_serial', tic; fdec(dec,S,l1); o=fdec(dec2,S,l3); t=toc;
        case 'dec2_bg', tic; f=parfeval(bg,@wDec,1,S,l1); o=fdec(dec,S,l3); fetchOutputs(f); t=toc;
        case 'dec2_proc', tic; f=parfeval(pp,@wDec,1,S,l1); o=fdec(dec,S,l3); fetchOutputs(f); t=toc;
        case 'CRC_serial'
            tic; a=fR1(S); b=r3fin(S,predict(netR3,Xfeat_gpu),gpu);
            d1=fdec(dec,S,a); o=fdec(dec2,S,b); if o.err, o=d1; end; t=toc;
        case 'CRC_async_serialdec'
            tic; y=predict(netR3,Xfeat_gpu); a=fR1(S); b=r3fin(S,y,gpu);
            d1=fdec(dec,S,a); o=fdec(dec2,S,b); if o.err, o=d1; end; t=toc;
        case 'CRC_async_procdec'
            tic; y=predict(netR3,Xfeat_gpu); a=fR1(S); f=parfeval(pp,@wDec,1,S,a);
            b=r3fin(S,y,gpu); o=fdec(dec,S,b); d1=fetchOutputs(f); if o.err, o=d1; end; t=toc;
        end
    end
end

function ll = fR1(S)    % identical steps to the original R1 timing block
[eC,nE]=nrChannelEstimate(S.carrier,S.rx,S.dIdx,S.dSym,'CDMLengths',S.pusch.DMRS.CDMLengths);
[pRx,pHe]=nrExtractResources(S.ind,S.rx,eC);
[pEq,c]=nrEqualizeMMSE(pRx,pHe,nE);
[ll,rs]=nrPUSCHDecode(S.carrier,S.puschN,pEq,nE);
c=nrLayerDemap(c); Qm=length(ll)/length(rs);
c=reshape(repmat(c{1}.',Qm,1),[],1); ll=ll.*c;
end
function ll = r3fin(S,L,gpu)    % wait, gather and descramble, as in the original
if ~isempty(gpu), wait(gpu); end
e=nrExtractResources(double(S.ind),-L(:,:,1:S.Qm));
ll=reshape(gather(extractdata(e.')),[],1);
ll=nrPUSCHDescramble(ll,S.pusch.NID,S.pusch.RNTI,[]);
end
function ll = wR3(S,X,netFile)
persistent net
if isempty(net), q=load(netFile,'netR3'); net=q.netR3; end
ll=r3fin(S,predict(net,gpuArray(dlarray(X,'SSCB'))),gpuDevice);
end
function p = pick(n,a,b)
if startsWith(n,'R5c'), p=det5c(a,b); else, p=det5(a,b); end
end
function p = det5(a,b)
if mean(double(a<0)~=double(b<0))>0.05, p=a; else, p=b; end
end
function p = det5c(a,b)
dm=double(a<0)~=double(b<0);
if sum(dm)==0, p=b; return; end
c1=abs(a)/max(median(abs(a)),1e-9); c3=abs(b)/max(median(abs(b)),1e-9);
if mean(c3(dm)>c1(dm))>0.5, p=b; else, p=a; end
end
function d = makeDec(S)
d=nrULSCHDecoder; d.MultipleHARQProcesses=true; d.TargetCodeRate=S.extra.TargetCodeRate;
d.LDPCDecodingAlgorithm=S.extra.LDPCDecodingAlgorithm;
d.MaximumLDPCIterationCount=S.extra.MaximumLDPCIterationCount; d.TransportBlockLength=S.tbs;
end
function o = fdec(d,S,ll)
[tb,err]=d(ll,S.pusch.Modulation,S.pusch.NumLayers,0,0); o.tb=gather(tb); o.err=gather(err);
end
function o = wDec(S,ll)
persistent d
if isempty(d), d=makeDec(S); end
o=fdec(d,S,ll);
end
function m = deep(e)
m = string(e.message);
try, for c=e.cause(:).', m = m+" <- "+deep(c{1}); end, catch, end
try, for c=e.remotecause(:).', m = m+" <- "+deep(c{1}); end, catch, end
end
