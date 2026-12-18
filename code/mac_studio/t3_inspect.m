% T3: inspect copied result files (read-only copies) and test candidate
% definitions of the Table IV rollback column. Writes nothing back to originals.
O = fullfile(getenv('HOME'),'paper3_mac_check','originals','Documents','MATLAB');
out = fullfile(getenv('HOME'),'paper3_mac_check','work','t3_out.txt');
if isfile(out), delete(out); end
diary(out); diary on;

f4 = fullfile(O,'paper3_session4','session4_results.mat');
fprintf('=== whos %s\n', f4); whos('-file', f4)
s4 = load(f4);
disp(s4.sp0); fprintf('detThresh = %g\n', s4.detThresh); fprintf('snrList = %s\n', mat2str(s4.snrList));
fn = fieldnames(s4.allResults);
paper = [5.7 16.6 14.7 23.1 23.9 19.7 16.6 10.4 13.5 60.5 2.0 18.0 94.7 19.6 18.7 10.4];
fprintf('\n%-10s %s\n','scenario','Rollback per SNR (%), -2:2:18');
RB = zeros(numel(fn),11); B1=RB; B3=RB; B5=RB;
for k = 1:numel(fn)
    r = s4.allResults.(fn{k});
    RB(k,:) = r.Rollback; B1(k,:)=r.BLER_R1; B3(k,:)=r.BLER_R3; B5(k,:)=r.BLER_R5;
    fprintf('%-10s %s\n', fn{k}, sprintf('%6.1f', 100*r.Rollback));
end

% Candidate definitions
c = struct();
c.mean_all        = mean(RB,2)*100;
c.mean_snr_ge0    = mean(RB(:,2:end),2)*100;
c.mean_snr_ge2    = mean(RB(:,3:end),2)*100;
c.mean_snr_ge4    = mean(RB(:,4:end),2)*100;
c.median_all      = median(RB,2)*100;
c.mean_excl100    = arrayfun(@(k) mean(RB(k,RB(k,:)<1))*100, (1:numel(fn))');
c.mean_where_R5lt1= arrayfun(@(k) mean(RB(k,B5(k,:)<1))*100, (1:numel(fn))');
c.mean_where_R5gt0= arrayfun(@(k) mean(RB(k,B5(k,:)>0))*100, (1:numel(fn))');
c.mean_where_R3lt1= arrayfun(@(k) mean(RB(k,B3(k,:)<1))*100, (1:numel(fn))');
c.mean_where_R1lt1= arrayfun(@(k) mean(RB(k,B1(k,:)<1))*100, (1:numel(fn))');
c.blerweighted    = sum(RB.*(1-B5),2)./sum(1-B5,2)*100;
names = fieldnames(c);
fprintf('\n%-10s %7s %7s', 'scenario', 'paper', 'log');
for i=2:numel(names), fprintf(' %9.9s', names{i}); end; fprintf('\n');
for k=1:numel(fn)
    fprintf('%-10s %7.1f %7.1f', fn{k}, paper(k), c.mean_all(k));
    for i=2:numel(names), fprintf(' %9.1f', c.(names{i})(k)); end; fprintf('\n');
end
fprintf('\nmax |candidate - paper| per definition:\n');
for i=1:numel(names), fprintf('  %-18s %6.2f   (rows matching within 0.05: %d/16)\n', names{i}, max(abs(c.(names{i})-paper')), sum(abs(c.(names{i})-paper')<0.05)); end

% Ratio paper/log
fprintf('\npaper/log ratio: %s\n', sprintf('%.3f ', paper'./c.mean_all));
fprintf('log - paper     : %s\n', sprintf('%.1f ', c.mean_all-paper'));

% Other result files
for ff = {fullfile(O,'paper3_session5','session5a_targeted_results.mat'), ...
          fullfile(O,'paper3_session6','session6_results.mat'), ...
          fullfile(O,'paper3_session7','session7_results.mat'), ...
          fullfile(O,'paper3_session1b','session1b_results.mat')}
    fprintf('\n=== whos %s\n', ff{1}); whos('-file', ff{1})
end
s5a = load(fullfile(O,'paper3_session5','session5a_targeted_results.mat'));
disp(fieldnames(s5a));
if isfield(s5a,'allResults')
  g = fieldnames(s5a.allResults);
  for k=1:numel(g)
    r = s5a.allResults.(g{k}); t = fieldnames(r);
    fprintf('%s fields: %s\n', g{k}, strjoin(t',', '));
    for j=1:numel(t)
      if startsWith(t{j},'tau') && isfield(r.(t{j}),'Rollback')
        fprintf('   %s Rollback(%%): %s  mean=%.1f\n', t{j}, sprintf('%5.1f',100*r.(t{j}).Rollback), 100*mean(r.(t{j}).Rollback));
      end
    end
  end
end
s1b = load(fullfile(O,'paper3_session1b','session1b_results.mat'));
disp(fieldnames(s1b));
diary off;
