function [P, O, N] = campaign_analyze(folder)
%campaign_analyze  Offline selection rules and statistics from campaign_run CSVs.
% P: one row per scenario, SNR and stream/rule: BLER with Wilson 95% interval,
%    false-trust rate (R3 chosen, R3 fails, R1 passes) and harmful-rollback
%    rate (R1 chosen, R1 fails, R3 passes), per slot.
% O: one row per scenario and stream/rule: SNR at 10% BLER and, for the
%    detectors, the rollback rate at the simulated SNR nearest that crossing.
%    Rollback is never averaged over SNR.
% Gates (decision of 18 Dec 2026), each with LS and LMMSE fallback:
%    G1  R1 if DM-RS AddPos is not 0 or 1.   G1q  G1, or QPSK.
%    G2  G1, or doppler_est > 500 Hz, or delay_est_ns > 300 ns (per-slot estimates;
%        NaN Doppler counts as inside).   H5 / H5c  G1, then R5 / R5c on the rest.
%    The estimates lie on a grid, so the G2 tests fire from 550 Hz and 450 ns.
% N: channel-estimate NMSE per scenario and SNR; worse=1 where LMMSE is worse.
% rollback in P and summary_rollback.csv: share of slots in which the rule
%    leaves R3 for R1. For CRC_* that is every slot in which R3 fails its CRC.
% Crossing: linear in SNR and log10(BLER) between the two points around 10%;
%    linear in BLER if one of them has no errors. No floor value is substituted.
f = dir(fullfile(folder,'campaign_*.csv')); T = cell(numel(f),1);
for k=1:numel(f), T{k} = readtable(fullfile(folder,f(k).name),'TextType','string'); end
T = vertcat(T{:}); assert(isscalar(unique(T.scriptSHA)),'Records come from different script versions');
assert(height(unique(T(:,{'scenarioIdx','snrIdx','seedIdx','slotIdx'})))==height(T),'Duplicate slots');
P = table; O = table; N = table; Q2 = table;
for sc = unique(T.scenario).'
    A = T(T.scenario==sc,:); snr = unique(A.snr_dB).'; B = []; RB = []; names = strings(0);
    g1 = any(sc==["dmrs_2","C1","C2"]); qpsk = any(sc==["mod_QPSK","C4"]);   % configuration known to the gNB
    for s = snr
        x = A(A.snr_dB==s,:); n = height(x); e3 = logical(x.crcErr_R3); row = table;
        tf = x.doppler_est>500+1e-6; td = x.delay_est_ns>300+1e-6; g1s = repmat(g1,n,1);   % tolerance: 300 ns is stored with rounding
        Q2 = [Q2; table(sc,s,n,mean(tf),mean(td),mean(tf|td),'VariableNames',{'scenario','snr_dB','slots','dopplerTest','delayTest','either'})]; %#ok<AGROW>
        add = @(name,e,rb,ft,hr)table(sc,s,name,n,mean(e),wil(sum(e),n,-1),wil(sum(e),n,1),rb,ft,hr, ...
            'VariableNames',{'scenario','snr_dB','rule','slots','BLER','lo95','hi95','rollback','falseTrust','harmfulRollback'});
        for r = ["R0","R1LS","R1LMMSE","R3"], row = [row; add(r,logical(x.("crcErr_"+r)),NaN,NaN,NaN)]; end %#ok<AGROW>
        for v = ["LS","LMMSE"]
            e1 = logical(x.("crcErr_R1"+v)); d = x.("d_"+v); c = x.("nS_"+v)>0 & ~(x.("vote_"+v)>0.5);
            for q = {"R5_"+v, d>0.05; "R5c_"+v, c; "G1_"+v, g1s; "G1q_"+v, g1s|qpsk; ...
                     "G2_"+v, g1s|tf|td; "H5_"+v, g1s|d>0.05; "H5c_"+v, g1s|c}.'
                b = q{2}; e = e3; e(b) = e1(b);
                row = [row; add(q{1},e,mean(b),mean(~b&e3&~e1),mean(b&e1&~e3))]; %#ok<AGROW>
            end
            row = [row; add("CRC_"+v,e1&e3,mean(e3),NaN,NaN)]; %#ok<AGROW>
        end
        m = @(y)10*log10(mean(10.^(y/10))); a = m(x.nmse_LS_dB); b = m(x.nmse_LMMSE_dB);
        N = [N; table(sc,s,n,a,b,b-a,median(x.nmse_LS_dB),median(x.nmse_LMMSE_dB),mean(x.nmse_LMMSE_dB>x.nmse_LS_dB),b>a, ...
            'VariableNames',{'scenario','snr_dB','slots','nmse_LS_dB','nmse_LMMSE_dB','diff_dB','median_LS_dB','median_LMMSE_dB','slotsWorse','worse'})]; %#ok<AGROW>
        P = [P; row]; B = [B, row.BLER]; RB = [RB, row.rollback]; names = row.rule; %#ok<AGROW>
    end
    for k=1:numel(names)
        c = cross10(snr,B(k,:)); rb = NaN; at = NaN;
        if ~isnan(c) && any(~isnan(RB(k,:))), [~,j] = min(abs(snr-c)); rb = RB(k,j); at = snr(j); end
        O = [O; table(sc,names(k),c,at,rb,'VariableNames',{'scenario','rule','snr_at_10pct','rollback_snr','rollback_rate'})]; %#ok<AGROW>
    end
end
Q = P(~isnan(P.rollback),{'scenario','snr_dB','rule','rollback'});
writetable(unstack(Q,'rollback','rule'),fullfile(folder,'summary_rollback.csv'));
writetable(N,fullfile(folder,'summary_nmse.csv')); writetable(Q2,fullfile(folder,'summary_g2_tests.csv'));
writetable(P,fullfile(folder,'summary_points.csv')); writetable(O,fullfile(folder,'summary_operating.csv'));
end
function v = wil(k,n,s)
z=1.959964; p=k/n; v=(p+z^2/(2*n)+s*z*sqrt(p*(1-p)/n+z^2/(4*n^2)))/(1+z^2/n); v=min(max(v,0),1);
end
function c = cross10(s,b)
c=NaN; i=find(b(1:end-1)>0.1 & b(2:end)<=0.1,1); if isempty(i), return; end
if b(i+1)>0, g=@log10; else, g=@(x)x; end
c=s(i)+(g(0.1)-g(b(i)))/(g(b(i+1))-g(b(i)))*(s(i+1)-s(i));
end
