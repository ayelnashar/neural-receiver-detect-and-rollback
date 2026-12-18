function drift_campaign(action, slotsPerSec)
%drift_campaign  Option B (scenarios 23 to 30): "coarse", "plan", "run".
% Same procedure as coarse_scan.m and full_campaign.m. Rules fixed before any run in
% reports/preregistration_option_B.md.
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); D=fullfile(root,'results','lenovo','drift'); g=fullfile(D,'campaign_grid.csv');
ids=["I1a","I1b","I2a","I2b","I3a","I3b","I4a","I4b"]; if ~isfolder(D), mkdir(D); end
switch action
case "coarse"
    o=fullfile(D,'coarse_v4'); campaign_run(Scenarios=["I2a","I4a","I4b"],SNRs=-2:2:30,Seeds=99,OutDir=o,Workers=18);
    P=campaign_analyze(o); assert(height(unique(P(:,1:2)))==51&&all(P.slots==200)); disp('COARSE COMPLETE');
case "plan"
    campaign_analyze(fullfile(D,'coarse_v3_kept'));      % I1a I1b I2b I3a I3b: v4 equals v3 bit for bit (check_v4.m)
    rd=@(f)readtable(fullfile(D,f,'summary_operating.csv'),'TextType','string'); O=[rd('coarse_v3_kept');rd('coarse_v4')]; G=table;
    for id=ids
        x=O(O.scenario==id,:); c=x.snr_at_10pct; s=[];
        for v=c(~isnan(c)).', s=union(s,ceil(2*(v-2))/2:0.5:floor(2*(v+2))/2); end
        if isempty(s), s=[18 24 30]; end
        if isnan(c(x.rule=="R3")), s=union(s,30); end       % amendment A4: 2000 slots at the highest SNR
        s=reshape(s,1,[]);
        miss=strjoin(x.rule(isnan(c)),' '); if miss=="", miss="none"; end
        G=[G;table(id,numel(s),min(s),max(s),string(strjoin(compose("%g",s)," ")),miss,'VariableNames',{'scenario','points','first','last','snrs','noCrossing'})]; %#ok<AGROW>
    end
    writetable(G,g); disp(G(:,[1:4 6])); n=2000*sum(G.points);
    fprintf('%d SNR points, %d slots, projected %.2f h at %.1f slots/s\n',sum(G.points),n,n/slotsPerSec/3600,slotsPerSec);
case "run"
    G=readtable(g,'TextType','string','Delimiter',','); t0=tic;
    for k=1:height(G)
        for attempt=1:3
            try
                campaign_run(Scenarios=G.scenario(k),SNRs=str2double(split(G.snrs(k))).',Seeds=1:10,OutDir=fullfile(D,'campaign'),Workers=18); break
            catch e
                fprintf('ATTEMPT %d FAILED for %s: %s\n',attempt,G.scenario(k),e.message); delete(gcp('nocreate')); if attempt==3, rethrow(e); end
            end
        end
        fprintf('%s done, %d of %d scenarios, %.2f h elapsed\n',G.scenario(k),k,height(G),toc(t0)/3600);
    end
    P=campaign_analyze(fullfile(D,'campaign')); assert(all(P.slots==2000)); fprintf('DRIFT CAMPAIGN COMPLETE: %d slots\n',2000*sum(G.points));
end
end
