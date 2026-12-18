function i2a_original(action)
%i2a_original  "I2a, original pre-registered definition": script v3 unchanged, scenario I2a only.
% "coarse" scans, sets the grid with the rule of drift_campaign.m and projects the time; "run" does the
% full campaign. Run from any folder; campaign_run must resolve to the v3 copy.
here=fileparts(mfilename('fullpath')); code=fileparts(here); v3=fullfile(code,'campaign_v3_I2a_original'); cd(v3); addpath(here,'-end');
assert(strcmpi(which('campaign_run'),fullfile(v3,'campaign_run.m')),'Wrong campaign_run');
D=fullfile(fileparts(code),'results','lenovo','I2a_original'); g=fullfile(D,'campaign_grid.csv');
switch action
case "coarse"
    parpool('Processes',18); t=tic; o=fullfile(D,'coarse');
    campaign_run(Scenarios="I2a",SNRs=-2:2:30,Seeds=99,OutDir=o,Workers=18); rate=17*200/toc(t);
    [P,O]=campaign_analyze(o); assert(all(P.slots==200)&&height(P)==17*20); s=[];
    for v=O.snr_at_10pct(~isnan(O.snr_at_10pct)).', s=union(s,ceil(2*(v-2))/2:0.5:floor(2*(v+2))/2); end
    if isnan(O.snr_at_10pct(O.rule=="R3")), s=union(s,30); end
    s=reshape(s,1,[]); writetable(table("I2a",numel(s),string(strjoin(compose("%g",s)," ")),'VariableNames',{'scenario','points','snrs'}),g);
    disp(O(:,1:3)); fprintf('%s\n%d points, %d slots, projected %.2f h at %.1f slots/s\n',strjoin(compose("%g",s)," "),numel(s),2000*numel(s),2000*numel(s)/rate/3600,rate);
case "run"
    G=split(readlines(g,'EmptyLineRule','skip'),','); s=str2double(split(strtrim(G(2,3)))).';
    if isfile(fullfile(D,'campaign_grid_added.csv')), A=split(readlines(fullfile(D,'campaign_grid_added.csv'),'EmptyLineRule','skip'),','); s=union(s,str2double(split(strtrim(A(2,2)))).'); end
    assert(~any(isnan(s))); o=fullfile(D,'campaign'); campaign_run(Scenarios="I2a",SNRs=s,Seeds=1:10,OutDir=o,Workers=18);
    P=campaign_analyze(o); assert(all(P.slots==2000)&&height(P)==20*numel(s)); fprintf('I2A ORIGINAL COMPLETE: %d slots\n',2000*numel(s));
end
end
