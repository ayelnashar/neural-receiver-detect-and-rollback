function full_campaign(action, slotsPerSec)
%full_campaign  "plan": size the full campaign from the coarse scan. "run": execute that plan.
% Grid: every 0.5 dB point within +/-2 dB of every 10% BLER crossing found in
% the coarse scan (all receivers and all selection rules), 10 seeds x 200 slots.
% The plan is saved once and reused, so "run" can be restarted after a stop.
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); L=fullfile(root,'results','lenovo'); g=fullfile(L,'campaign_grid.csv');
if action=="plan"
    O=readtable(fullfile(L,'coarse','summary_operating.csv'),'TextType','string'); G=table;
    for id=unique(O.scenario,'stable').'
        x=O(O.scenario==id,:); c=x.snr_at_10pct; s=[];
        for v=c(~isnan(c)).', s=union(s,ceil(2*(v-2))/2:0.5:floor(2*(v+2))/2); end, s=reshape(s,1,[]);
        miss=strjoin(x.rule(isnan(c)),' '); if miss=="", miss="none"; end
        G=[G;table(id,numel(s),min([s NaN]),max([s NaN]),string(strjoin(compose("%g",s)," ")),miss,'VariableNames',{'scenario','points','first','last','snrs','noCrossing'})]; %#ok<AGROW>
    end
    writetable(G,g); disp(G(:,[1:4 6])); n=2000*sum(G.points);
    fprintf('%d SNR points, %d slots, projected %.2f h at %.1f slots/s\n',sum(G.points),n,n/slotsPerSec/3600,slotsPerSec);
else
    G=readtable(g,'TextType','string','Delimiter',','); t0=tic;
    for k=1:height(G)
        if G.points(k)==0, fprintf('%s skipped: no crossing\n',G.scenario(k)); continue; end
        for attempt=1:3
            try
                campaign_run(Scenarios=G.scenario(k),SNRs=str2double(split(G.snrs(k))).',Seeds=1:10,OutDir=fullfile(L,'campaign'),Workers=18); break
            catch e
                fprintf('ATTEMPT %d FAILED for %s: %s\n',attempt,G.scenario(k),e.message); delete(gcp('nocreate')); if attempt==3, rethrow(e); end
            end
        end
        fprintf('%s done, %d of %d scenarios, %.2f h elapsed\n',G.scenario(k),k,height(G),toc(t0)/3600);
    end
    [P,~,~]=campaign_analyze(fullfile(L,'campaign')); assert(all(P.slots==2000)); fprintf('CAMPAIGN COMPLETE: %d slots\n',2000*sum(G.points));
end
end
