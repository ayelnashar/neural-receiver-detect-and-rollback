function pcw_campaign(action)
%pcw_campaign  Confidently-wrong-bit fraction with script v5: "run", then "analyze" (writes summary_pcw.csv).
% Specification: reports/prespecification_pcw_tau.md
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); D=fullfile(root,'results','lenovo','pcw'); o=fullfile(D,'campaign'); ids=["baseline","dmrs_2"]; snr=-2:2:18;
if action=="run", campaign_run(Scenarios=ids,SNRs=snr,Seeds=1:10,OutDir=o,Workers=18); end
rng(20261220); R=["R1LS","R1LMMSE","R3"]; B=1000; W=table;
for id=ids
    M=cell(1,11); boot=zeros(B,3,11);
    for k=1:11
        T=cell(10,1); for s=1:10, T{s}=readtable(fullfile(o,sprintf('campaign_%s_snr%+05.1f_seed%02d_n200.csv',id,snr(k),s)),'TextType','string','Delimiter',','); end
        T=vertcat(T{:}); assert(height(T)==2000&&isscalar(unique(T.scriptSHA))); M{k}=T{:,"p_cw_"+R};
        for b=1:B, boot(b,:,k)=mean(M{k}(randi(2000,2000,1),:),1); end      % same slots for the three receivers
        ci=sort(boot(:,:,k));
        for r=1:3, W=[W; table(id,string(snr(k)),R(r),2000,mean(M{k}(:,r)),ci(26,r),ci(975,r),mean(T.("bitErr_"+R(r))./T.G),mean(T.("crcErr_"+R(r))),'VariableNames',{'scenario','snr_dB','receiver','slots','p_cw','lo95','hi95','rawBER','BLER'})]; end %#ok<AGROW>
    end
    p=snr>=12; m=mean(cell2mat(cellfun(@(x)mean(x,1),M(p).','UniformOutput',false)),1); ci=sort(mean(boot(:,:,p),3));
    for r=1:3, W=[W; table(id,"plateau 12-18",R(r),8000,m(r),ci(26,r),ci(975,r),NaN,NaN,'VariableNames',W.Properties.VariableNames)]; end %#ok<AGROW>
end
writetable(W,fullfile(D,'summary_pcw.csv')); fprintf('P_CW COMPLETE: %d rows\n',height(W));
end
