function tau_ensemble_check(part)
%tau_ensemble_check  Second calculation of summary_tau.csv and summary_ensemble.csv, independent of tau_ensemble.py.
% Own reading, rules, crossing and bootstrap (slots drawn one by one, seed 20261222; only a scale check for the
% intervals because the random draws differ). part: "" (1-22), "drift" or "I2a_original".
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); L=fullfile(root,'results','lenovo'); c=fullfile(L,part,'campaign'); f=dir(fullfile(c,'campaign_*_snr*.csv')); T=cell(numel(f),1);
v=["scenario","snr_dB","crcErr_R1LS","crcErr_R1LMMSE","crcErr_R3","d_LS","nS_LS","vote_LS","d_LMMSE","nS_LMMSE","vote_LMMSE"]; op=detectImportOptions(fullfile(c,f(1).name),'Delimiter',','); op.SelectedVariableNames=v; op=setvartype(op,"scenario","string");
for k=1:numel(f), T{k}=readtable(fullfile(c,f(k).name),op); end, T=vertcat(T{:}); if part=="I2a_original", T.scenario(:)="I2a, original pre-registered definition"; end
a=readtable(fullfile(L,'tau_ensemble','summary_tau.csv'),'TextType','string','Delimiter',','); a.rule="tau"+compose("%.2f",a.tau); e=readtable(fullfile(L,'tau_ensemble','summary_ensemble.csv'),'TextType','string','Delimiter',',');
n=["scenario","fallback","rule","snr_at_10pct","lo95","hi95","operating_snr","BLER_at_operating","rollback","harmfulRollback","falseTrust","gain_over_R3","gain_over_R3_lo","gain_over_R3_hi","gain_over_R1","gain_over_R1_lo","gain_over_R1_hi"]; S=[a(:,n);e(:,n)];
tau=[.01 .02 .05 .1 .2 .5]; names=["tau"+compose("%.2f",tau),"OR","AND"]; B=1000; rng(20261222); mp=0; mi=0; nrow=0; w=[0 0]; worst="";
for sc=unique(T.scenario).'
    X=T(T.scenario==sc,:); g=unique(X.snr_dB).'; K=numel(g); E=zeros(18,K); BS=zeros(B,18,K); U=zeros(16,3,K);
    for k=1:K
        x=X(X.snr_dB==g(k),:); e3=x.crcErr_R3==1; M=[x.crcErr_R1LS==1, x.crcErr_R1LMMSE==1]; Z=false(2000,18); assert(height(x)==2000);
        for q=1:2
            if q==1, d=x.d_LS; s=x.nS_LS; o=x.vote_LS; else, d=x.d_LMMSE; s=x.nS_LMMSE; o=x.vote_LMMSE; end
            hard=d>0.05; soft=s>0&~(o>0.5); trust3=[~(d>tau), ~hard|~soft, ~hard&~soft];
            for j=1:8, t=trust3(:,j); y=(t&e3)|(~t&M(:,q)); i=8*(q-1)+j; Z(:,i)=y; U(i,:,k)=[mean(~t) mean(~t&M(:,q)&~e3) mean(t&e3&~M(:,q))]; end
        end
        if k==1, R3=false(2000,K); end, R3(:,k)=e3; Z(:,17:18)=M; E(:,k)=mean(Z).';
        A=double([Z e3]); if k==1, B3=zeros(B,K); end
        for b=1:B, m=sum(A(randi(2000,2000,1),:),1)/2000; BS(b,:,k)=m(1:18); B3(b,k)=m(19); end
    end
    c3=x10(g,mean(R3)); b3=arrayfun(@(b)x10(g,B3(b,:)),(1:B).'); C=arrayfun(@(i)x10(g,E(i,:)),1:18); BC=nan(B,18); for i=1:18, for b=1:B, BC(b,i)=x10(g,squeeze(BS(b,i,:)).'); end, end
    for q=1:2, for j=1:8
        i=8*(q-1)+j; fb=["LS","LMMSE"]; r=S(S.scenario==sc&S.fallback==fb(q)&S.rule==names(j),:); assert(height(r)==1); nrow=nrow+1; cr=C(i);
        if isnan(cr), at=K; assert(isnan(r.snr_at_10pct)); else, [~,at]=min(abs(g-cr)); mp=max(mp,abs(cr-r.snr_at_10pct)); end
        mp=max([mp abs(r.operating_snr-g(at)) abs(r.BLER_at_operating-E(i,at)) abs([r.rollback r.harmfulRollback r.falseTrust]-U(i,:,at))]);
        for p={cr,BC(:,i),r.snr_at_10pct,r.lo95,r.hi95; c3-cr,b3-BC(:,i),r.gain_over_R3,r.gain_over_R3_lo,r.gain_over_R3_hi; C(16+q)-cr,BC(:,16+q)-BC(:,i),r.gain_over_R1,r.gain_over_R1_lo,r.gain_over_R1_hi}.'
            assert(isnan(p{1})==isnan(p{3})); if isnan(p{1}), continue; end, mp=max(mp,abs(p{1}-p{3}));
            y=sort(p{2}(~isnan(p{2}))); if numel(y)<.95*B, continue; end, l=y([floor(.025*numel(y))+1 floor(.975*numel(y))]).'; if isnan(p{4}), continue; end
            dd=max(abs(l-[p{4} p{5}])); w=w+[1 dd>0.1]; if dd>mi, mi=dd; worst=sc+" "+fb(q)+" "+names(j)+sprintf(" mine [%.2f, %.2f], file [%.2f, %.2f]",l,p{4},p{5}); end
        end
    end, end
end
fprintf('part "%s": %d rows; largest difference of crossings, gains, BLER, rollback, harmful rollback, false trust: %.2g\n',part,nrow,mp); assert(mp<1e-9);
fprintf('intervals with other random draws: %d compared, %d differ by more than 0.1 dB, largest %.3f dB (%s)\n',w(1),w(2),mi,worst);
end
function c=x10(s,b)
c=NaN; i=find(b(1:end-1)>.1&b(2:end)<=.1,1); if isempty(i), return; end
if b(i+1)>0, t=(log10(.1)-log10(b(i)))/(log10(b(i+1))-log10(b(i))); else, t=(b(i)-.1)/b(i); end, c=s(i)+t*(s(i+1)-s(i));
end
