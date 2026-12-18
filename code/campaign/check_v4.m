% v4 against v2 (scenarios 1 to 22) and v3 (I1a I1b I2b I3a I3b): seed 1, 200 slots. Prints no BLER.
% 10 dB where the v2 campaign has it, otherwise the middle of that scenario's grid.
root=fileparts(fileparts(fileparts(mfilename('fullpath')))); L=fullfile(root,'results','lenovo'); o=fullfile(L,'verify_v4'); rd=@(f)readtable(f,'TextType','string','Delimiter',',');
G=readtable(fullfile(L,'campaign_grid.csv'),'TextType','string','Delimiter',','); S=strings(0); X=[];
for k=1:height(G), s=str2double(split(G.snrs(k))); v=10; if ~ismember(10,s), v=s(ceil(end/2)); end, S(end+1)=G.scenario(k); X(end+1)=v; end %#ok<SAGROW>
S=[S "I1a" "I1b" "I2b" "I3a" "I3b"]; X=[X 10 10 10 10 10]; u=unique(X); bad=0;
for v=u, campaign_run(Scenarios=S(X==v),SNRs=v,Workers=18,OutDir=o); end
for k=1:numel(S)
 f=sprintf('campaign_%s_snr%+05.1f_seed01_n200.csv',S(k),X(k)); d='campaign'; if startsWith(S(k),"I"), d='verify_v3'; end
 a=rd(fullfile(o,f)); b=rd(fullfile(L,d,f)); assert(isequal(a.Properties.VariableNames,b.Properties.VariableNames)&&height(a)==200);
 n=setdiff(a.Properties.VariableNames,{'scriptSHA','slot_ms'}); same=sum(cellfun(@(c)isequaln(a.(c),b.(c)),n)); bad=bad+(same<numel(n));
 fprintf('%-10s %5.1f dB against %s: %d of %d columns bit-identical\n',S(k),X(k),b.scriptSHA{1}(1:8),same,numel(n));
end
fprintf('scenarios with any difference: %d of %d\n',bad,numel(S)); assert(bad==0);
