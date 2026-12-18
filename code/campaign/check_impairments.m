% Tests the impairment stage alone on a known, noise-free signal (no receiver, no BLER)
here=fileparts(mfilename('fullpath')); addpath(fullfile(here,'..','mathworks_example_R2025b'));
imp=campaign_run(Mode="test"); sp=struct('NSizeGrid',26,'SubcarrierSpacing',15,'ModulationType',"16QAM",'CodeRate',658/1024);
sp=hGetAdditionalSystemParameters(sp,DisplayParameterSummary=false); c=sp.Carrier; wi=nrOFDMInfo(c); rng(1);
cp=min(wi.CyclicPrefixLengths); fprintf('FFT %d, fs %.2f MHz, CP lengths %s\n',wi.Nfft,wi.SampleRate/1e6,mat2str(unique(wi.CyclicPrefixLengths)));
X=reshape(nrSymbolModulate(randi([0 1],312*14*4,1),'16QAM'),312,14); off=7; w=[zeros(off,1);nrOFDMModulate(c,X);zeros(40,1)]*[1 1]; z=zeros(size(w));
tm=(cumsum([0 wi.SymbolLengths(1:13)])+wi.CyclicPrefixLengths(1:14)+wi.Nfft/2)/wi.SampleRate; k=(0:311).';
go=@(t,v)imp(struct('Imp',t,'ImpVal',v),c,wi,w,z,off);
for v=[300 750], Y=go("cfo",v); p=unwrap(angle(sum(Y(:,:,1).*conj(X)))); q=polyfit(tm,p/(2*pi),1); fprintf('CFO %g Hz: measured %.2f Hz, phase at slot start %.3f rad, EVM after common phase %.1f dB\n',v,q(1),2*pi*q(2),evm(Y(:,:,1),X.*exp(1j*p))); end
for v=[-.25 .25], [Y,~,r]=go("timing",v); H=mean(Y(:,:,1)./X,2); q=polyfit(k,unwrap(angle(H)),1); fprintf('Timing %+.2f CP: shift %d samples, measured ramp %.2f samples, residual after ramp %.1f dB\n',v,r.imp_shift,q(1)*wi.Nfft/(2*pi),evm(Y(:,:,1),X.*H)); end
for v=[200 1000], d=[]; for t=1:400, Y=go("phasenoise",v); p=angle(sum(Y(:,:,1).*conj(X))); d=[d, angle(exp(1j*diff(p)))]; end %#ok<AGROW>
 T=mean(diff(tm)); f=1-wi.Nfft/wi.SampleRate/(3*T); fprintf('Phase noise %g Hz: variance of phase step between symbols %.4f rad^2, Wiener theory %.4f (averaged over the FFT window)\n',v,var(d),2*pi*v*T*f); end
for v=[10 0], p=zeros(1,400); sir=p; for t=1:400, [Y,Yn,r]=go("nbi",v); e=any(abs(Y-Yn)>0,[2 3]); kk=find(e); assert(numel(kk)==72&&kk(end)-kk(1)==71&&kk(1)==12*r.imp_prb0+1&&max(abs(Yn(:,:,1)-X),[],'all')<1e-9); p(t)=r.imp_prb0; sir(t)=r.imp_sir_dB; end
 fprintf('Interference SIR %g dB: measured mean %.2f dB, 72 subcarriers every time, start PRB %d to %d (%d different)\n',v,mean(sir),min(p),max(p),numel(unique(p))); end
function e=evm(a,b), e=10*log10(sum(abs(a-b).^2,'all')/sum(abs(b).^2,'all')); end
