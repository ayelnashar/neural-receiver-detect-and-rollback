function files = campaign_run(opts)
%campaign_run  Per-slot campaign for the Paper 3 TCCN revision (single source).
%
%   campaign_run(Scenarios="baseline", SNRs=[8 10 12], Seeds=1, Slots=200)
%
%   Every slot is an independent channel realization. On the same received
%   grid it runs R0 (perfect CSI), R1-LS (practical), R1-LMMSE (Doppler-aware)
%   and R3 (DeepRx_2M), decodes all four LLR streams and writes one CSV row.
%   No selection rule is applied here: R5, R5c, configuration-aware fallback
%   and CRC-assisted selection are evaluated offline from the rows.
%
%   Seed of a slot, used for BOTH the global stream and the channel object:
%       1e8*scenarioIdx + 1e6*snrIdx + 1e3*seedIdx + slotIdx
%   (approved 18 Dec 2026; replaces 1e9*scenarioIdx). MATLAB stream seeds must be
%   below 2^32, so 1e9 fails from scenario 5 on. 1e8 is unique for
%   scenarioIdx<=41, snrIdx<=99, seedIdx<=999, slotIdx<=999.
%   snrIdx is a fixed index of the 0.5 dB grid: snrIdx = 2*(SNR+10)+1.
%   slotIdx is 0-based and is also carrier.NSlot.
%
%   Decoder soft buffers are cleared before every slot. Without this, a
%   failed block is soft-combined with the next, unrelated block.
%
%   One CSV per (scenario, SNR, seed). Finished files are skipped, so an
%   interrupted run can be restarted with the same command.
%
%   Scenarios 23 to 30 (I1a to I4b) pass the received signal through one hidden
%   impairment (function impair) that no receiver is told about. It is off for
%   scenarios 1 to 22. R0 keeps the genie channel of the unimpaired link.
%
%   Mode="paper" reproduces the seeding of the original session4 script (one
%   continuous channel run per point, no buffer clearing). It exists only to
%   verify this file against the published numbers.

arguments
    opts.Scenarios (1,:) string = "baseline"
    opts.SNRs (1,:) double = 10
    opts.Seeds (1,:) double = 1
    opts.Slots (1,1) double = 200
    opts.Workers (1,1) double = 0          % 0 = serial
    opts.Machine (1,1) string = "lenovo"
    opts.OutDir (1,1) string = ""
    opts.UseGPU (1,1) logical = canUseGPU
    opts.Mode (1,1) string {mustBeMember(opts.Mode,["campaign","paper","test"])} = "campaign"
end
if opts.Mode=="test", files = @impair; return; end   % handle for check_impairments.m
here = fileparts(mfilename('fullpath')); code = fileparts(here);
need = {fullfile(code,'mathworks_example_R2025b'), fullfile(code,'original')};
addpath(need{:});
assert(isfile(fullfile(need{1},'hGetAdditionalSystemParameters.m')),'R2025b helper missing');
netFile = fullfile(code,'mathworks_example_R2026a','DeepRx_2M.mat');   % weights identical to the paper's netR3
if opts.OutDir=="", opts.OutDir = fullfile(fileparts(code),'results',opts.Machine,'campaign'); end
if ~isfolder(opts.OutDir), mkdir(opts.OutDir); end
assert(opts.Slots<=1000,'slotIdx must stay below 1000');
opts.ScriptSHA = fileSHA([mfilename('fullpath') '.m']); fprintf('campaign_run.m SHA-256 %s\n',opts.ScriptSHA);

U = struct('sc',{},'snr',{},'seed',{},'file',{});
for id = opts.Scenarios
    sc = scenario(id);
    for snr = opts.SNRs
        for seed = opts.Seeds
            f = fullfile(opts.OutDir, sprintf('%s_%s_snr%+05.1f_seed%02d_n%d.csv',opts.Mode,id,snr,seed,opts.Slots));
            U(end+1) = struct('sc',sc,'snr',snr,'seed',seed,'file',string(f)); %#ok<AGROW>
        end
    end
end
files = [U.file]; todo = U(~isfile(files));
fprintf('%d units, %d already done\n', numel(U), numel(U)-numel(todo));
if isempty(todo), return; end
if opts.Workers>0
    p = gcp('nocreate');
    if isempty(p) || p.NumWorkers~=opts.Workers, delete(p); parpool('Processes',opts.Workers); end
end
t0 = tic;
parfor (i = 1:numel(todo), opts.Workers)
    addpath(need{:});
    runUnit(todo(i), opts, netFile);
end
fprintf('finished %d units in %.1f s\n', numel(todo), toc(t0));
end

function h = fileSHA(f)
if ispc, [e,t] = system(['certutil -hashfile "' f '" SHA256']); else, [e,t] = system(['shasum -a 256 "' f '"']); end
assert(e==0,'Cannot hash the script'); h = lower(char(regexp(t,'\<[0-9a-fA-F]{64}\>','match','once'))); assert(numel(h)==64);
end

% ------------------------------------------------------------------ scenarios
function s = scenario(id)
ids = ["baseline","chan_CDLB","chan_CDLD","chan_TDLB","chan_TDLC","chan_TDLD","chan_TDLE", ...
       "dop_50","dop_200","dop_500","mod_QPSK","dmrs_0","dmrs_2","ds_30ns","ds_100ns","ds_1000ns", ...
       "C1","C2","C3","C4","C5","C6", ...
       "I1a","I1b","I2a","I2b","I3a","I3b","I4a","I4b"];
s = struct('id',id,'idx',find(ids==id),'ChannelModel',"CDL-C",'DelaySpread',300e-9, ...
    'Doppler',5,'Modulation',"16QAM",'AddPos',1,'Imp',"none",'ImpVal',0);
assert(~isempty(s.idx),'Unknown scenario %s.',id);
switch id
    case "chan_CDLB", s.ChannelModel="CDL-B"; case "chan_CDLD", s.ChannelModel="CDL-D";
    case "chan_TDLB", s.ChannelModel="TDL-B"; case "chan_TDLC", s.ChannelModel="TDL-C";
    case "chan_TDLD", s.ChannelModel="TDL-D"; case "chan_TDLE", s.ChannelModel="TDL-E";
    case "dop_50", s.Doppler=50; case "dop_200", s.Doppler=200; case "dop_500", s.Doppler=500;
    case "mod_QPSK", s.Modulation="QPSK"; case "dmrs_0", s.AddPos=0; case "dmrs_2", s.AddPos=2;
    case "ds_30ns", s.DelaySpread=30e-9; case "ds_100ns", s.DelaySpread=100e-9; case "ds_1000ns", s.DelaySpread=1000e-9;
    case "C1", s.AddPos=2; s.Doppler=500;                 % combined scenarios, decision of 18 Dec 2026
    case "C2", s.AddPos=2; s.Doppler=200;
    case "C3", s.Doppler=500; s.DelaySpread=1000e-9;
    case "C4", s.Modulation="QPSK"; s.Doppler=500;
    case "C5", s.ChannelModel="TDL-E"; s.Doppler=200;
    case "C6", s.DelaySpread=30e-9; s.Doppler=500;
    case "I1a", s.Imp="cfo"; s.ImpVal=300;                % hidden drift, pre-registered 18 Dec 2026; Hz
    case "I1b", s.Imp="cfo"; s.ImpVal=750;
    case "I2a", s.Imp="timing"; s.ImpVal=-0.25;           % early by 0.25 CP, from the default window (amendment A1)
    case "I2b", s.Imp="timing"; s.ImpVal=0.25;            % late by 0.25 CP past the CP end = window 0.75 CP after the default
    case "I3a", s.Imp="phasenoise"; s.ImpVal=200;         % 3 dB linewidth, Hz
    case "I3b", s.Imp="phasenoise"; s.ImpVal=1000;
    case "I4a", s.Imp="nbi"; s.ImpVal=10;                 % SIR on the interfered PRBs, dB
    case "I4b", s.Imp="nbi"; s.ImpVal=0;
end
end

% ---------------------------------------------------------------- one CSV file
function runUnit(u, opts, netFile)
persistent net
if isempty(net), q = load(netFile,'net'); net = q.net; end
paper = opts.Mode=="paper"; sc = u.sc;
snrIdx = round(2*(u.snr+10))+1;
assert(abs(2*(u.snr+10)+1-snrIdx)<1e-9 && snrIdx>=1 && snrIdx<=99,'SNR not on the 0.5 dB grid');

% Configuration from the MathWorks R2025b helper: array [1 1 2 1 1], cell ID 0
sp = struct('NSizeGrid',26,'SubcarrierSpacing',15,'ModulationType',sc.Modulation,'CodeRate',658/1024);
sp = hGetAdditionalSystemParameters(sp, DisplayParameterSummary=false);
sp.PUSCH.DMRS.DMRSAdditionalPosition = sc.AddPos;
sp.PUSCH.DMRS.DMRSConfigurationType = 1;
assert(isequal(sp.RxAntennaSize,[1 1 2 1 1]) && sp.Carrier.NCellID==0,'Unexpected helper configuration');
wi = nrOFDMInfo(sp.Carrier);
if startsWith(sc.ChannelModel,"CDL")
    ch = nrCDLChannel; swapTransmitAndReceive(ch);
    ch.TransmitAntennaArray.Size = sp.TxAntennaSize; ch.ReceiveAntennaArray.Size = sp.RxAntennaSize;
    ch.TransmitAntennaArray.Element = 'isotropic';   ch.ReceiveAntennaArray.Element = '38.901';
    ch.CarrierFrequency = 3.5e9;
else
    ch = nrTDLChannel; swapTransmitAndReceive(ch);
    ch.NumTransmitAntennas = sp.NTxAnts; ch.NumReceiveAntennas = sp.NRxAnts;
end
ch.DelayProfile = sc.ChannelModel; ch.DelaySpread = sc.DelaySpread;
ch.MaximumDopplerShift = sc.Doppler; ch.SampleRate = wi.SampleRate;
ci = info(ch); maxDelay = ci.MaximumChannelDelay; pathFilters = getPathFilters(ch);

enc = nrULSCH; enc.MultipleHARQProcesses = true; enc.TargetCodeRate = sp.PUSCHExtension.TargetCodeRate;
dec = cell(1,4);
for k=1:4
    dec{k} = nrULSCHDecoder; dec{k}.MultipleHARQProcesses = true;
    dec{k}.TargetCodeRate = sp.PUSCHExtension.TargetCodeRate;
    dec{k}.LDPCDecodingAlgorithm = sp.PUSCHExtension.LDPCDecodingAlgorithm;
    dec{k}.MaximumLDPCIterationCount = sp.PUSCHExtension.MaximumLDPCIterationCount;
end
old = RandStream.getGlobalStream; restore = onCleanup(@()RandStream.setGlobalStream(old));
if paper
    RandStream.setGlobalStream(RandStream('Threefry','Seed',sc.idx*1000+(u.snr+2)/2+1)); reset(ch);
end
rows = cell(opts.Slots,1);
for slotIdx = 0:opts.Slots-1
    t0 = tic;
    if paper
        seed = NaN;
    else
        seed = 1e8*sc.idx + 1e6*snrIdx + 1e3*u.seed + slotIdx;
        RandStream.setGlobalStream(RandStream('Threefry','Seed',seed));
        release(ch); ch.Seed = seed; reset(ch);
        for k=1:4, resetSoftBuffer(dec{k},0); end
    end
    r = oneSlot(sp, sc, u.snr, slotIdx, ch, maxDelay, pathFilters, wi, enc, dec, net, opts.UseGPU);
    id = struct('scenario',sc.id,'scenarioIdx',sc.idx,'snr_dB',u.snr,'snrIdx',snrIdx,'seedIdx',u.seed, ...
        'slotIdx',slotIdx,'slotSeed',seed,'machine',opts.Machine,'gpu',opts.UseGPU,'scriptSHA',string(opts.ScriptSHA));
    r.slot_ms = 1e3*toc(t0);
    rows{slotIdx+1} = [struct2table(id) struct2table(r)];
end
T = vertcat(rows{:});
fmt = T; v = varfun(@(x)isfloat(x),T,'OutputFormat','uniform');
for n = T.Properties.VariableNames(v), fmt.(n{1}) = compose("%.17g",T.(n{1})); end
tmp = u.file + ".part"; writetable(fmt,tmp,'FileType','text','QuoteStrings','none'); movefile(tmp,u.file);
end

% -------------------------------------------------------------------- one slot
function r = oneSlot(sp, sc, snr, slotIdx, ch, maxDelay, pathFilters, wi, enc, dec, net, useGPU)
carrier = sp.Carrier; carrier.NSlot = slotIdx; pusch = sp.PUSCH; px = sp.PUSCHExtension;
[ind, ii] = nrPUSCHIndices(carrier, pusch);
tbs = nrTBS(pusch.Modulation, pusch.NumLayers, numel(pusch.PRBSet), ii.NREPerPRB, px.TargetCodeRate, px.XOverhead);
tb = randi([0 1], tbs, 1, "int8"); setTransportBlock(enc, tb, 0);
cw = enc(pusch.Modulation, pusch.NumLayers, ii.G, 0, 0);
grid = nrResourceGrid(carrier, sp.NTxAnts); grid(ind) = nrPUSCH(carrier, pusch, cw);
dSym = nrPUSCHDMRS(carrier, pusch); dInd = nrPUSCHDMRSIndices(carrier, pusch);
grid(dInd) = dSym; dGrid = nrResourceGrid(carrier, 1); dGrid(dInd) = dSym;

late = 0; if sc.Imp=="timing", late = max(0,round(sc.ImpVal*min(wi.CyclicPrefixLengths))); end
tx = [nrOFDMModulate(carrier, grid); zeros(maxDelay+late, sp.NTxAnts)];
[rx, gains, times] = ch(tx);
N0 = 1/sqrt(sp.NRxAnts*double(wi.Nfft)*10^(snr/10));
noise = N0*randn(size(rx),"like",rx); rx = rx + noise;
offset = nrPerfectTimingEstimate(gains, pathFilters);        % perfect synchronisation, as in the paper
if sc.Imp=="none"
    Y = nrOFDMDemodulate(carrier, rx(1+offset:end,:));
else
    [Y, ~, rec] = impair(sc, carrier, wi, rx, noise, offset);
end

% R0: perfect CSI
H0 = nrPerfectChannelEstimate(carrier, gains, pathFilters, offset, times);
n0 = nrOFDMDemodulate(carrier, noise(1+offset:end,:)); n0 = var(n0(:));
L{1} = mmse(carrier, pusch, ind, Y, H0, n0);
% R1-LS: practical estimator of the paper
[H1, n1] = nrChannelEstimate(carrier, Y, dInd, dSym, 'CDMLengths', pusch.DMRS.CDMLengths);
L{2} = mmse(carrier, pusch, ind, Y, H1, n1);
% R1-LMMSE: Doppler-aware estimator
[H2, n2, hyp] = lmmse(Y, dInd, dSym, carrier);
L{3} = mmse(carrier, pusch, ind, Y, H2, n2);
% R3: DeepRx_2M
raw = Y.*conj(dGrid);
X = dlarray(cat(3,real(Y),imag(Y),real(dGrid),imag(dGrid),real(raw),imag(raw)),'SSCB');
if useGPU, X = gpuArray(X); end
Z = predict(net, X); Qm = ii.G/ii.Gd/pusch.NumLayers;
e = nrExtractResources(double(ind), -Z(:,:,1:Qm));
L{4} = nrPUSCHDescramble(reshape(gather(extractdata(e.')),[],1), pusch.NID, pusch.RNTI, []);

err = false(1,4); raw4 = zeros(1,4);
for k=1:4
    dec{k}.TransportBlockLength = tbs;
    [~, err(k)] = dec{k}(L{k}, pusch.Modulation, pusch.NumLayers, 0, 0);
    raw4(k) = sum((L{k}<0)~=logical(cw));
end
[dA,sA,vA] = compareStreams(L{2},L{4}); [dB,sB,vB] = compareStreams(L{3},L{4});
nmse = @(H)10*log10(sum(abs(H-H0).^2,'all')/sum(abs(H0).^2,'all'));
h = H0(157,8,1);
r = struct('crcErr_R0',err(1),'crcErr_R1LS',err(2),'crcErr_R1LMMSE',err(3),'crcErr_R3',err(4), ...
    'bitErr_R0',raw4(1),'bitErr_R1LS',raw4(2),'bitErr_R1LMMSE',raw4(3),'bitErr_R3',raw4(4), ...
    'd_LS',dA,'nS_LS',sA,'vote_LS',vA,'d_LMMSE',dB,'nS_LMMSE',sB,'vote_LMMSE',vB, ...
    'doppler_true',sc.Doppler,'doppler_est',hyp.fd,'delay_est_ns',hyp.tau*1e9, ...
    'nvar_perfect',n0,'nvar_LS',n1,'nvar_LMMSE',n2,'nmse_LS_dB',nmse(H1),'nmse_LMMSE_dB',nmse(H2), ...
    'TBS',tbs,'G',ii.G,'hRef_re',real(h),'hRef_im',imag(h));
if sc.Imp~="none", for f = string(fieldnames(rec)).', r.(f) = rec.(f); end, end
% v5: confidently wrong coded bits, |L| > ln(4) with the wrong sign, as a fraction of all coded bits
pcw = @(l)mean(abs(l)>log(4) & (l<0)~=logical(cw));
r.p_cw_R1LS = pcw(L{2}); r.p_cw_R1LMMSE = pcw(L{3}); r.p_cw_R3 = pcw(L{4});
end

% ------------------------------------------------------------ hidden impairment
function [Y, Yn, rec] = impair(sc, carrier, wi, rx, noise, offset)
% Applies one impairment to the received signal and returns the grid Y that all
% receivers use. Yn is Y without the interference, returned for the test script
% only: no receiver is told about the interference (amendment A2). Random draws follow the noise draw.
% Phase is zero at the start of the slot (perfect timing), the reference of R0.
n = size(rx,1); fs = wi.SampleRate; phi = zeros(n,1); shift = 0; frac = 0.5;
switch sc.Imp
    case "cfo"
        phi = 2*pi*sc.ImpVal*((0:n-1).'-offset)/fs;
    case "phasenoise"      % Wiener phase: increment variance 2*pi*linewidth/fs
        phi = cumsum(sqrt(2*pi*sc.ImpVal/fs)*randn(n,1)); phi = phi-phi(1+offset);
    case "timing"
        % Early: counted from the default window, which starts in the middle of the CP.
        % Late: counted from the end of the CP (fraction 1), so that it causes ISI.
        if sc.ImpVal>0, frac = 1; end
        shift = round(sc.ImpVal*min(wi.CyclicPrefixLengths));
end
first = 1+offset+shift; w = rx.*exp(1j*phi);
w = [zeros(max(0,1-first),size(w,2)); w(max(1,first):end,:)];   % zeros fall inside the first CP only
Y = nrOFDMDemodulate(carrier, w, 'CyclicPrefixFraction', frac); Yn = Y;
assert(size(Y,2)==carrier.SymbolsPerSlot,'Incomplete slot');
rec = struct('imp_shift',shift,'imp_phaseEnd',phi(end),'imp_prb0',NaN,'imp_sir_dB',NaN);
if sc.Imp=="nbi"           % independent complex Gaussian on every RE and antenna of 6 PRBs
    S = nrOFDMDemodulate(carrier, rx(1+offset:end,:)-noise(1+offset:end,:));
    p0 = randi([0 carrier.NSizeGrid-6]); k = 12*p0+(1:72); P = mean(abs(S(k,:,:)).^2,'all');
    J = sqrt(P/10^(sc.ImpVal/10)/2)*(randn([72 size(Y,2) size(Y,3)])+1j*randn([72 size(Y,2) size(Y,3)]));
    Y(k,:,:) = Y(k,:,:)+J; rec.imp_prb0 = p0; rec.imp_sir_dB = 10*log10(P/mean(abs(J).^2,'all'));
end
end

function ll = mmse(carrier, pusch, ind, Y, H, nv)
[y, g] = nrExtractResources(ind, Y, H); [eq, csi] = nrEqualizeMMSE(y, g, nv);
[ll, s] = nrPUSCHDecode(carrier, pusch, eq, nv);
csi = nrLayerDemap(csi); Qm = length(ll)/length(s);
ll = ll.*reshape(repmat(csi{1}.',Qm,1),[],1);
end

function [d, nS, vote] = compareStreams(a, b)
% d: hard-bit disagreement. vote: share of disagreeing bits on which R3 (b)
% has the larger median-normalised |LLR|; NaN when no bit disagrees.
S = (a<0)~=(b<0); d = mean(S); nS = sum(S); vote = NaN;
if nS>0
    ca = abs(a)/max(median(abs(a)),1e-9); cb = abs(b)/max(median(abs(b)),1e-9);
    vote = mean(cb(S)>ca(S));
end
end

% ------------------------------------------------- Doppler-aware LMMSE estimator
function [H, nv, hyp] = lmmse(Y, dInd, dSym, carrier)
% Separable LMMSE (Wiener) interpolation from the LS values at the DM-RS.
% Frequency correlation: exponential power-delay profile with its mean delay
% removed. Time correlation: Jakes, J0(2*pi*fd*dt). RMS delay, Doppler and
% noise ratio are chosen per slot by maximum likelihood on the pilots only;
% no true channel parameter is used. With one DM-RS symbol Doppler cannot be
% observed: the estimate is NaN and the channel is held constant in time.
persistent key tab
[K, Nsym, Nr] = size(Y); [k, l] = ind2sub([K Nsym], double(dInd));
ls_ = unique(l); Nt = numel(ls_); kp = k(l==ls_(1));
assert(numel(k)==numel(kp)*Nt,'DM-RS grid is not rectangular');
kk = jsonencode({kp,ls_,K,carrier.SubcarrierSpacing});
if ~isequal(key,kk), tab = buildTables(kp, ls_, K, Nsym, carrier); key = kk; end
h = zeros(numel(kp),Nt,Nr);
for a=1:Nr, y = Y(:,:,a); h(:,:,a) = reshape(y(double(dInd)).*conj(dSym),[],Nt); end
% Remove the mean delay, estimated from the phase between neighbouring pilots
step = kp(2)-kp(1);
slope = angle(sum(h(2:end,:,:).*conj(h(1:end-1,:,:)),'all'))/step;
h = h.*exp(-1j*slope*kp);
r = reshape(10.^(-(-5:2.5:40)/10),1,1,[]); Np = numel(kp);
% Step 1: delay spread, treating DM-RS symbols as separate observations
best = inf;
for it=1:numel(tab.tau)
    E = sum(abs(pagemtimes(tab.U{it},'ctranspose',h,'none')).^2,[2 3]); D = tab.lam{it}+r;
    J = Np*Nt*Nr*log(sum(E./D,1)/(Np*Nt*Nr)) + Nt*Nr*sum(log(D),1);
    [m, ir] = min(J(:)); if m<best, best=m; t_=it; r_=ir; end
end
A = pagemtimes(tab.U{t_},'ctranspose',h,'none'); f_ = 1;
% Step 2: Doppler and noise ratio for that delay spread
if Nt>1
    best = inf;
    for jf=1:numel(tab.fd)
        E = sum(abs(pagemtimes(A,tab.V{jf})).^2,3); D = tab.lam{t_}.*tab.mu{jf}+r;
        J = Np*Nt*Nr*log(sum(E./D,[1 2])/(Np*Nt*Nr)) + Nr*sum(log(D),[1 2]);
        [m, ir] = min(J(:)); if m<best, best=m; f_=jf; r_=ir; end
    end
end
D = tab.lam{t_}.*tab.mu{f_}+r(r_); B = pagemtimes(A,tab.V{f_});
nv = r(r_)*sum(abs(B).^2./D,'all')/(Np*Nt*Nr);
H = pagemtimes(pagemtimes(tab.G{t_}, B./D), tab.W{f_}).*exp(1j*slope*(1:K).');
hyp = struct('tau',tab.tau(t_),'fd',tab.fd(f_)); if Nt==1, hyp.fd = NaN; end
end

function t = buildTables(kp, ls_, K, Nsym, carrier)
t.tau = [0 10 20 30 50 75 100 150 200 300 450 700 1000 1500]*1e-9;
t.fd  = [0 10 25 50 75 100 150:50:900];
w = 2*pi*carrier.SubcarrierSpacing*1e3;
for i=1:numel(t.tau)
    R = @(dk)exp(1j*w*dk*t.tau(i))./(1+1j*w*dk*t.tau(i));
    C = R(kp-kp.'); [U,S] = eig((C+C')/2,'vector');
    t.U{i} = U; t.lam{i} = max(S,0); t.G{i} = R((1:K).'-kp.')*U;
end
o = nrOFDMInfo(carrier); n = o.SymbolLengths(1:Nsym); c = o.CyclicPrefixLengths(1:Nsym);
tm = (cumsum([0 n(1:end-1)]) + c + o.Nfft/2)/o.SampleRate;     % symbol centres
for j=1:numel(t.fd)
    C = besselj(0,2*pi*t.fd(j)*abs(tm(ls_).'-tm(ls_))); [V,S] = eig((C+C')/2,'vector');
    t.V{j} = V; t.mu{j} = max(S,0).'; t.W{j} = V.'*besselj(0,2*pi*t.fd(j)*abs(tm(ls_).'-tm));
end
end
