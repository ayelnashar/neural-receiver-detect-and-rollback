% Does GPU time depend on the item that ran just before? Rebuilds the seeded order.
q=load('../../results/lenovo/L1_latency/L1_single_mixed_n100.mat'); T=q.raw{:,:}; n=q.raw.Properties.VariableNames; K=numel(n);
s=RandStream('Threefry','Seed',43); prev=nan(110,K); last=NaN;
for r=1:110, o=randperm(s,K); for k=o, prev(r,k)=last; last=k; end, end
prev=prev(11:end,:);
g=ismember(n,{'R3_GPU','R3only','R5_serial','R5c_serial','R5_async','R5c_async','CRC_serial','CRC_async_serialdec'});
X=T(:,g)-min(T(:,g)); P=prev(:,g);
fprintf('Excess over own minimum (ms), by preceding item\n');
for k=1:K, v=X(P==k); if ~isempty(v), fprintf('%-20s n=%3d median=%6.1f  share>100ms=%.2f\n',n{k},numel(v),median(v),mean(v>100)); end, end
% Same R3 call, back to back, then after an idle gap or a CPU-only gap
gpu=gpuDevice; a=load('C:\Users\yelna\OneDrive\Documents\Matlabfull\paper3_session2\R5_init.mat','netR3'); V=L1_slot();
f=@()gather(extractdata(predict(a.netR3,V.Xfeat_gpu)));
for i=1:10, f(); end
c={'back-to-back','after 50 ms idle','after 350 ms idle','after GPU alloc churn'};
for j=1:4, t=zeros(40,1);
 for i=1:40
  if j==2, pause(.05); elseif j==3, pause(.35); elseif j==4, z=gpuArray(rand(300,'single')); z=z*z; wait(gpu); clear z; end
  tic; f(); wait(gpu); t(i)=toc*1e3; end
 fprintf('%-24s median=%.1f p95=%.1f max=%.1f\n',c{j},median(t),prctile(t,95),max(t)); end
